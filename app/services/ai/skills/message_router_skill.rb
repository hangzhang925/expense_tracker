module Ai
  module Skills
    class MessageRouterSkill
      Result = Struct.new(:intent, :tool_payload, keyword_init: true)

      EXPENSE_HINTS = /
        \b(spent|paid|bought|cost|purchase|receipt|save)\b|
        [\$]\d|
        \d+(?:\.\d{1,2})?\s*(?:usd|dollars?)|
        \u8bb0\u8d26|\u82b1\u4e86|\u6ca1\u6709\u5c0f\u7968|\u5c0f\u7968|\u4eca\u5929|\u6628\u5929
      /ix

      CONFIRM_HINTS = /\b(save|confirm|looks good|done)\b|^\s*(ok|yes)\s*$|\u4fdd\u5b58|\u786e\u8ba4|\u5c31\u8fd9\u6837/ix
      DISCARD_HINTS = /
        \b(discard|delete|remove|cancel|start over|new one)\b|
        \u5220|\u5220\u6389|\u5220\u4e86|\u4e0d\u8981\u4e86|\u53d6\u6d88|\u91cd\u65b0\u5f00\u59cb|\u91cd\u65b0\u6765|\u8bb0\u5f55\u4e2a\u65b0\u7684
      /ix

      def self.call(...)
        new(...).call
      end

      def initialize(thread:, user_message:, draft:)
        @thread = thread
        @user_message = user_message
        @draft = draft
        @content = user_message.content.to_s.strip
      end

      def call
        intent = if confirm_message?
          "confirm_draft"
        elsif discard_message?
          "discard_draft"
        elsif expense_message?
          "parse_expense"
        else
          "conversation_follow_up"
        end

        Result.new(
          intent:,
          tool_payload: {
            skill: "message_router",
            intent:,
            has_active_draft: @draft.present?
          }
        )
      end

      private

      def confirm_message?
        @draft&.ready_for_confirmation? && @content.match?(CONFIRM_HINTS)
      end

      def discard_message?
        @draft.present? && @content.match?(DISCARD_HINTS)
      end

      def expense_message?
        return true if @user_message.attachments.attached?
        return true if @draft.present?

        @content.match?(EXPENSE_HINTS)
      end
    end
  end
end
