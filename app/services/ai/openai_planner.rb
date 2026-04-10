require "base64"
require "json"
require "net/http"
require "securerandom"

module Ai
  class OpenaiPlanner
    class ConnectionError < StandardError; end

    Result = Struct.new(
      :assistant_message,
      :draft_attributes,
      :missing_fields,
      :should_confirm,
      :tool_payload,
      keyword_init: true
    )

    ENDPOINT = URI("https://api.openai.com/v1/chat/completions")

    def self.available?
      ENV["OPENAI_API_KEY"].present?
    end

    def self.call(...)
      new(...).call
    end

    def initialize(thread:, user_message:, categories:, draft:)
      @thread = thread
      @user_message = user_message
      @categories = categories
      @draft = draft
      @collections = thread.ledger.expense_collections.active.order(updated_at: :desc).limit(6)
    end

    def call
      raise ConnectionError, "Unable to connect to AI model" unless self.class.available?

      response = perform_request
      content = response.dig("choices", 0, "message", "content").to_s
      payload = JSON.parse(content)
      draft_attributes = build_draft_attributes(payload["draft"] || {})
      Result.new(
        assistant_message: payload["assistant_message"].presence || fallback_assistant_message(draft_attributes),
        draft_attributes:,
        missing_fields: Array(payload["missing_fields"]).map(&:to_s),
        should_confirm: payload["should_confirm"] == true,
        tool_payload: {
          planner: "openai",
          model: response["model"],
          request_id: response["id"]
        }
      )
    rescue JSON::ParserError => error
      Rails.logger.warn("AI planner response error: #{error.class} #{error.message}")
      raise ConnectionError, "Unable to connect to AI model"
    end

    private

    def perform_request
      http = Net::HTTP.new(ENDPOINT.host, ENDPOINT.port)
      http.use_ssl = true
      request = Net::HTTP::Post.new(ENDPOINT)
      request["Authorization"] = "Bearer #{ENV.fetch('OPENAI_API_KEY')}"
      request["Content-Type"] = "application/json"
      request["X-Client-Request-Id"] = SecureRandom.uuid
      request.body = JSON.generate(
        model: ENV.fetch("OPENAI_MODEL", "gpt-5.4-mini"),
        response_format: { type: "json_object" },
        messages: [
          { role: "system", content: system_prompt },
          *conversation_messages,
          user_message_payload
        ]
      )
      response = http.request(request)
      body = JSON.parse(response.body)
      raise ConnectionError, body.dig("error", "message") || "Unable to connect to AI model" unless response.is_a?(Net::HTTPSuccess)

      body
    rescue Timeout::Error, Errno::ECONNREFUSED, Errno::ECONNRESET, SocketError, IOError, SystemCallError, JSON::ParserError => error
      Rails.logger.warn("AI planner transport error: #{error.class} #{error.message}")
      raise ConnectionError, "Unable to connect to AI model"
    end

    def system_prompt
      <<~PROMPT
        You are an expense tracking assistant for a personal finance app.
        Your job is to understand the latest user message and decide how to update a single active expense draft.
        Return JSON only with this shape:
        {
          "assistant_message": "short natural reply",
          "draft": {
            "merchant_name": "string or null",
            "amount": "decimal string or null",
            "expense_date": "YYYY-MM-DD or null",
            "expense_category_name": "one of the allowed categories or null",
            "expense_collection_name": "one of the allowed collections or null",
            "notes": "string or null",
            "has_receipt": true,
            "needs_receipt": false
          },
          "missing_fields": ["merchant", "amount", "date", "category"],
          "should_confirm": false
        }
        Rules:
        - Only use category names from this list: #{category_names.join(', ')}.
        - Only use collection names from this list: #{collection_names.join(', ')}.
        - Do not assign a collection unless the user explicitly mentions one in the latest message.
        - If the user uploaded a receipt image, use it to infer merchant, amount, and date when possible.
        - For messages like "今天去Costco花了500", merchant_name should be "Costco".
        - For Costco-like warehouse/supermarket merchants, prefer a grocery/supermarket category when one exists. If you are unsure, leave category null instead of guessing.
        - Keep assistant_message short and action-oriented.
        - should_confirm can be true only if merchant_name, amount, expense_date, and expense_category_name are all known.
        - If you are unsure about a field, return null for that field and ask a follow-up in assistant_message.
        Current draft snapshot: #{current_draft_snapshot.to_json}
      PROMPT
    end

    def conversation_messages
      @thread.messages.last(6).filter_map do |message|
        next if message == @user_message
        next unless [ AiMessage::ROLE_USER, AiMessage::ROLE_ASSISTANT ].include?(message.role)

        { role: message.role, content: message.content }
      end
    end

    def user_message_payload
      content = []
      if @user_message.content.present?
        content << { type: "text", text: @user_message.content }
      end

      @user_message.attachments.each do |attachment|
        content << {
          type: "image_url",
          image_url: {
            url: data_url_for(attachment),
            detail: "low"
          }
        }
      end

      { role: "user", content: content.presence || @user_message.content }
    end

    def data_url_for(attachment)
      "data:#{attachment.blob.content_type};base64,#{Base64.strict_encode64(attachment.download)}"
    end

    def current_draft_snapshot
      return {} unless @draft

      {
        merchant_name: @draft.merchant_name,
        amount: @draft.amount&.to_s("F"),
        expense_date: @draft.expense_date&.iso8601,
        expense_category_name: @draft.expense_category&.name,
        expense_collection_name: @draft.expense_collection&.name,
        has_receipt: @draft.has_receipt,
        needs_receipt: @draft.needs_receipt
      }
    end

    def category_names
      @categories.map(&:name)
    end

    def collection_names
      @collections.map(&:name)
    end

    def build_draft_attributes(payload)
      attrs = {}
      attrs[:merchant_name] = payload["merchant_name"].presence if payload.key?("merchant_name")
      attrs[:amount] = BigDecimal(payload["amount"]) if payload["amount"].present?
      attrs[:expense_date] = Date.iso8601(payload["expense_date"]) if payload["expense_date"].present?
      attrs[:expense_category] = @categories.find { |category| category.name == payload["expense_category_name"] } if payload["expense_category_name"].present?
      attrs[:expense_collection] = @collections.find { |collection| collection.name == payload["expense_collection_name"] } if payload["expense_collection_name"].present?
      attrs[:notes] = payload["notes"].presence if payload.key?("notes")
      attrs[:has_receipt] = payload["has_receipt"] unless payload["has_receipt"].nil?
      attrs[:needs_receipt] = payload["needs_receipt"] unless payload["needs_receipt"].nil?
      attrs
    rescue ArgumentError, Date::Error
      {}
    end

    def fallback_assistant_message(draft_attributes)
      return "I have what I need. I'll save this expense now." if draft_attributes[:expense_category].present?

      "I started a draft for this expense and need one more detail before I save it."
    end
  end
end
