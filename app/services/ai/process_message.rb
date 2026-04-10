module Ai
  class ProcessMessage
    def self.call(...)
      new(...).call
    end

    def initialize(thread:, user_message:)
      @thread = thread
      @user_message = user_message
    end

    def call
      categories = ExpenseCategory.active.for_ledger(@thread.ledger)
      draft = @thread.active_draft || build_draft
      route = Ai::Skills::MessageRouterSkill.call(thread: @thread, user_message: @user_message, draft:)

      if route.intent == "confirm_draft"
        return confirm_draft_flow(draft, route)
      end

      if route.intent == "discard_draft"
        return discard_draft_flow(draft, route)
      end

      skill_result = Ai::Skills::ExpenseParseSkill.call(thread: @thread, user_message: @user_message, categories:, draft:)

      apply_result_to_draft(draft, skill_result)
      tool_message = @thread.messages.create!(
        role: AiMessage::ROLE_TOOL,
        content: "Draft synchronized",
        tool_name: "update_expense_draft",
        tool_payload: route.tool_payload.merge(skill_result.tool_payload).merge(
          draft_id: draft.id,
          draft_status: draft.status
        )
      )

      assistant_message = @thread.messages.create!(
        role: AiMessage::ROLE_ASSISTANT,
        content: skill_result.assistant_message
      )

      @thread.update!(
        title: next_title_for(draft),
        last_message_at: assistant_message.created_at
      )

      {
        assistant_message:,
        tool_message:,
        draft:
      }
    end

    private

    def build_draft
      @thread.expense_entry_drafts.create!(
        user: @thread.user,
        ledger: @thread.ledger,
        source_message: @user_message,
        metadata: { "source" => "ai_thread" }
      )
    end

    def apply_result_to_draft(draft, skill_result)
      attrs = skill_result.draft_attributes.dup
      category = attrs.delete(:expense_category)
      attrs[:expense_category] = category if category
      attrs[:source_message] ||= @user_message
      attrs[:metadata] = draft.metadata.merge(
        "last_missing_fields" => skill_result.missing_fields,
        "planner" => skill_result.tool_payload["planner"],
        "skill" => skill_result.tool_payload["skill"],
        "last_user_message_id" => @user_message.id
      )

      draft.assign_attributes(attrs)
      draft.receipts.attach(@user_message.attachments.blobs) if @user_message.attachments.attached?
      draft.has_receipt = true if draft.receipts.attached?
      draft.status = draft.ready_for_confirmation? ? ExpenseEntryDraft::STATUS_READY : ExpenseEntryDraft::STATUS_DRAFT
      draft.save!
    end

    def next_title_for(draft)
      return draft.merchant_name if draft.merchant_name.present?

      @thread.title.presence || "New session"
    end

    def confirm_draft_flow(draft, route)
      expense_item = draft.confirm!
      tool_message = @thread.messages.create!(
        role: AiMessage::ROLE_TOOL,
        content: "Draft confirmed",
        tool_name: "confirm_expense_draft",
        tool_payload: route.tool_payload.merge(
          draft_id: draft.id,
          draft_status: draft.status,
          confirmed_expense_item_id: expense_item.id
        )
      )
      assistant_message = @thread.messages.create!(
        role: AiMessage::ROLE_ASSISTANT,
        content: "Saved. #{expense_item.merchant} is now in your ledger."
      )
      @thread.update!(title: next_title_for(draft), status: AiThread::STATUS_CLOSED, last_message_at: assistant_message.created_at)
      { assistant_message:, tool_message:, draft: }
    end

    def discard_draft_flow(draft, route)
      draft.soft_delete!
      tool_message = @thread.messages.create!(
        role: AiMessage::ROLE_TOOL,
        content: "Draft discarded",
        tool_name: "discard_expense_draft",
        tool_payload: route.tool_payload.merge(
          draft_id: draft.id,
          draft_status: draft.status
        )
      )
      assistant_message = @thread.messages.create!(
        role: AiMessage::ROLE_ASSISTANT,
        content: "Okay, I cleared that draft. Start a new expense whenever you're ready."
      )
      @thread.update!(status: AiThread::STATUS_CLOSED, last_message_at: assistant_message.created_at)
      { assistant_message:, tool_message:, draft: }
    end
  end
end
