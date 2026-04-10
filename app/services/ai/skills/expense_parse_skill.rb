module Ai
  module Skills
    class ExpenseParseSkill
      Result = Struct.new(
        :assistant_message,
        :draft_attributes,
        :missing_fields,
        :ready_to_save,
        :tool_payload,
        keyword_init: true
      )

      def self.call(...)
        new(...).call
      end

      def initialize(thread:, user_message:, categories:, draft:)
        @thread = thread
        @user_message = user_message
        @categories = categories
        @draft = draft
      end

      def call
        extraction = extractor.call(thread: @thread, user_message: @user_message, categories: @categories, draft: @draft)
        draft_attributes = extraction.draft_attributes.dup
        apply_default_date!(draft_attributes)
        history_match = apply_history_memory!(draft_attributes)
        snapshot = merged_snapshot(draft_attributes)
        missing_fields = missing_fields_for(snapshot)
        ready_to_save = missing_fields.empty?

        Result.new(
          assistant_message: assistant_message_for(snapshot:, missing_fields:, history_match:, extraction:),
          draft_attributes:,
          missing_fields:,
          ready_to_save:,
          tool_payload: extraction.tool_payload.merge(
            skill: "expense_parse",
            history_match: history_match.present?,
            history_match_count: history_match&.match_count
          )
        )
      end

      private

      def extractor
        OpenaiPlanner
      end

      def apply_history_memory!(draft_attributes)
        merchant_name = draft_attributes[:merchant_name].presence || @draft&.merchant_name
        history_match = Ai::History::MerchantLookup.call(ledger: @thread.ledger, merchant_name:)
        return nil unless history_match

        draft_attributes[:merchant_name] ||= history_match.merchant_name
        draft_attributes[:expense_category] = preferred_category_for(merchant_name, history_match) if !explicit_category_mentioned?
        history_match
      end

      def apply_default_date!(draft_attributes)
        return if draft_attributes[:expense_date].present? || @draft&.expense_date.present?
        return unless draft_attributes[:amount].present?

        draft_attributes[:expense_date] = Time.zone.today
      end

      def merged_snapshot(draft_attributes)
        {
          merchant_name: draft_attributes[:merchant_name].presence || @draft&.merchant_name,
          amount: draft_attributes[:amount].presence || @draft&.amount,
          expense_date: draft_attributes[:expense_date].presence || @draft&.expense_date,
          expense_category: draft_attributes[:expense_category].presence || @draft&.expense_category,
          expense_collection: draft_attributes[:expense_collection].presence || @draft&.expense_collection,
          has_receipt: draft_attributes.key?(:has_receipt) ? draft_attributes[:has_receipt] : @draft&.has_receipt
        }
      end

      def missing_fields_for(snapshot)
        [].tap do |fields|
          fields << "merchant" if snapshot[:merchant_name].blank?
          fields << "amount" if snapshot[:amount].blank?
          fields << "date" if snapshot[:expense_date].blank?
          fields << "category" if snapshot[:expense_category].blank?
        end
      end

      def assistant_message_for(snapshot:, missing_fields:, history_match:, extraction:)
        return ready_message(snapshot:, history_match:) if missing_fields.empty?

        extraction.assistant_message
      end

      def ready_message(snapshot:, history_match:)
        memory_note = if history_match
          " I matched #{snapshot[:merchant_name]} to your history and filled #{snapshot[:expense_category]&.name}."
        else
          ""
        end

        "Your draft is ready to save.#{memory_note} Review it below, tap Save if it looks good, or Edit to adjust anything."
      end

      def explicit_category_mentioned?
        content = normalized(@user_message.content)
        @categories.any? do |category|
          token = normalized(category.name)
          token.present? && content.include?(token)
        end
      end

      def normalized(value)
        value.to_s.downcase.scan(/[\p{Han}\p{Latin}\p{Nd}]+/u).join
      end

      def preferred_category_for(merchant_name, history_match)
        override = grocery_override_category(merchant_name)
        return override if override

        history_match.expense_category
      end

      def grocery_override_category(merchant_name)
        merchant_token = normalized(merchant_name)
        return nil unless merchant_token.include?("costco")

        @categories.find do |category|
          token = normalized(category.name)
          token.include?("grocery") || token.include?("grocer") || token.include?("market") || token.include?("supermarket")
        end
      end
    end
  end
end
