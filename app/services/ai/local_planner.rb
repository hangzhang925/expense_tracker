module Ai
  class LocalPlanner
    Result = Struct.new(
      :assistant_message,
      :draft_attributes,
      :missing_fields,
      :should_confirm,
      :tool_payload,
      keyword_init: true
    )

    AMOUNT_PATTERN = /(?:\$|usd\s*)?(\d+(?:\.\d{1,2})?)/i
    TODAY_HINTS = /today|\u4eca\u5929/i
    YESTERDAY_HINTS = /yesterday|\u6628\u5929/i
    NEGATIVE_RECEIPT_HINTS = /no receipt|without receipt|\u6ca1\u6709\u5c0f\u7968|\u6ca1\u5c0f\u7968/i
    EXPENSE_VERB_HINTS = /spent|paid|bought|purchase|\u82b1\u4e86|\u6d88\u8d39|\u4e70\u4e86|\u8bb0\u8d26/i
    MERCHANT_PATTERNS = [
      /(?:\u4eca\u5929|\u6628\u5929)?(?:\u53bb|\u5728)(?<merchant>[\p{Han}A-Za-z0-9&.'\-\s]{2,40}?)(?:\u82b1\u4e86|\u6d88\u8d39\u4e86|\u4e70\u4e86|\$|\d|$)/u,
      /(?:spent|paid|bought)\s+\$?\d+(?:\.\d{1,2})?\s+(?:at|from)\s+(?<merchant>[A-Za-z0-9&.'\-\s]{2,40})(?:$|\s)/i,
      /(?:at|from)\s+(?<merchant>[A-Za-z0-9&.'\-\s]{2,40}?)(?:\s+(?:for|on)\s+\$?\d|\s+\$?\d|$)/i,
      /^(?<merchant>[A-Za-z][A-Za-z0-9&.'\- ]{1,30})\s+\$?\d/i
    ].freeze
    MERCHANT_STOPWORDS = %w[today yesterday spent paid bought purchase no receipt save draft category receipt].freeze

    CATEGORY_HINT_GROUPS = [
      {
        names: %w[grocery groceries supermarket food market],
        keywords: %w[costco trader\ joe whole\ foods safeway hmart grocery groceries supermarket market produce]
      },
      {
        names: %w[dining restaurant cafe coffee food drink],
        keywords: %w[starbucks blue\ bottle coffee boba dining restaurant cafe lunch dinner]
      },
      {
        names: %w[fuel gas transport transportation],
        keywords: %w[shell chevron gas fuel uber lyft]
      }
    ].freeze

    def self.call(...)
      new(...).call
    end

    def initialize(thread:, user_message:, categories:, draft:)
      @thread = thread
      @user_message = user_message
      @categories = categories
      @draft = draft
      @content = user_message.content.to_s.strip
    end

    def call
      attrs = {}
      merchant = parsed_merchant
      attrs[:merchant_name] = merchant if merchant.present? && should_apply_merchant?(merchant)
      attrs[:amount] = parsed_amount if parsed_amount.present?
      attrs[:expense_date] = parsed_date if parsed_date.present?
      attrs[:expense_category] = matched_category
      attrs[:notes] = inferred_notes if inferred_notes.present?
      attrs[:has_receipt] = true if @user_message.attachments.attached?
      attrs[:has_receipt] = false if negative_receipt_signal?
      attrs[:needs_receipt] = true if asks_about_receipt?

      merged = merged_snapshot(attrs)
      missing_fields = []
      missing_fields << "merchant" if merged[:merchant_name].blank?
      missing_fields << "amount" if merged[:amount].blank?
      missing_fields << "date" if merged[:expense_date].blank?
      missing_fields << "category" if merged[:expense_category].blank?

      should_confirm = missing_fields.empty?
      assistant_message = build_message(merged:, missing_fields:, should_confirm:)

      Result.new(
        assistant_message:,
        draft_attributes: attrs.compact,
        missing_fields:,
        should_confirm:,
        tool_payload: {
          planner: "local",
          matched_category_name: attrs[:expense_category]&.name,
          attachment_count: @user_message.attachments.size,
          extracted_merchant: attrs[:merchant_name]
        }
      )
    end

    private

    def parsed_amount
      match = @content.match(AMOUNT_PATTERN)
      match && BigDecimal(match[1])
    rescue ArgumentError
      nil
    end

    def parsed_date
      today = Time.zone.today
      return today if @content.match?(TODAY_HINTS)
      return today.yesterday if @content.match?(YESTERDAY_HINTS)

      iso = @content.match(/\b(20\d{2}-\d{2}-\d{2})\b/)
      return Date.iso8601(iso[1]) if iso

      nil
    rescue Date::Error
      nil
    end

    def parsed_merchant
      return nil if @content.blank?

      MERCHANT_PATTERNS.each do |pattern|
        match = @content.match(pattern)
        next unless match

        merchant = cleanup_merchant(match[:merchant])
        return merchant if merchant.present?
      end

      title_token = @content.scan(/\b[A-Z][A-Za-z0-9&.'-]{1,24}\b/u).first
      cleanup_merchant(title_token)
    end

    def should_apply_merchant?(merchant)
      return false if merchant.blank?
      return false if MERCHANT_STOPWORDS.include?(merchant.downcase)
      return false if matched_category&.name == merchant
      return true if @content.match?(EXPENSE_VERB_HINTS)
      return true if parsed_amount.present?

      false
    end

    def cleanup_merchant(value)
      cleaned = value.to_s.strip.gsub(/\s+/, " ").sub(/[,.!?]+\z/, "")
      cleaned = cleaned.sub(/\A(?:\u7684|the)\s+/i, "")
      cleaned.presence
    end

    def matched_category
      explicit_category_match || heuristic_category_match
    end

    def explicit_category_match
      normalized_content = normalized(@content)
      @categories.find do |category|
        token = normalized(category.name)
        token.present? && normalized_content.include?(token)
      end
    end

    def heuristic_category_match
      normalized_content = normalized(@content)
      CATEGORY_HINT_GROUPS.each do |group|
        next unless group[:keywords].any? { |keyword| normalized_content.include?(normalized(keyword)) }

        category = @categories
          .filter_map do |entry|
            normalized_name = normalized(entry.name)
            match_index = group[:names].find_index { |name| normalized_name.include?(normalized(name)) }
            next if match_index.nil?

            [match_index, entry]
          end
          .min_by(&:first)
          &.last
        return category if category
      end

      nil
    end

    def inferred_notes
      return nil unless @content.length > 80

      @content
    end

    def asks_about_receipt?
      !@user_message.attachments.attached? && @draft&.has_receipt.nil?
    end

    def negative_receipt_signal?
      @content.match?(NEGATIVE_RECEIPT_HINTS)
    end

    def merged_snapshot(attrs)
      {
        merchant_name: attrs[:merchant_name].presence || @draft&.merchant_name,
        amount: attrs[:amount].presence || @draft&.amount,
        expense_date: attrs[:expense_date].presence || @draft&.expense_date,
        expense_category: attrs[:expense_category].presence || @draft&.expense_category,
        has_receipt: attrs.key?(:has_receipt) ? attrs[:has_receipt] : @draft&.has_receipt,
        needs_receipt: attrs.key?(:needs_receipt) ? attrs[:needs_receipt] : @draft&.needs_receipt
      }
    end

    def build_message(merged:, missing_fields:, should_confirm:)
      if should_confirm
        category_name = merged[:expense_category]&.name
        "I have everything I need. I'll save #{merged[:merchant_name]} for $#{format('%.2f', merged[:amount])} under #{category_name}."
      else
        prompts = missing_fields.map do |field|
          case field
          when "merchant" then "which merchant it was"
          when "amount" then "how much you spent"
          when "date" then "what date to use"
          when "category" then "which category to use"
          end
        end.compact
        receipt_prompt = if merged[:has_receipt].nil? && !@user_message.attachments.attached?
          " Also, do you have a receipt?"
        else
          ""
        end
        "I started a draft for you. I still need #{prompts.to_sentence}.#{receipt_prompt}"
      end
    end

    def normalized(value)
      value.to_s.downcase.scan(/[\p{Han}\p{Latin}\p{Nd}]+/u).join
    end
  end
end
