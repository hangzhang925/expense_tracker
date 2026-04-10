module Api
  class AiThreadsController < BaseController
    include AiPayloads

    before_action :require_current_ledger!
    before_action :set_thread, only: [ :show, :confirm, :discard, :link_expense ]

    def index
      threads = current_ledger.ai_threads.where(user: current_user).includes(:messages, :expense_entry_drafts).recent_first
      render json: { ai_threads: threads.map { |thread| thread_payload(thread) } }
    end

    def show
      render json: thread_detail_payload(@thread)
    end

    def create
      thread = current_ledger.ai_threads.create!(user: current_user, title: params[:title].presence || "New session", last_message_at: Time.current)
      render json: thread_detail_payload(thread), status: :created
    end

    def confirm
      draft = @thread.active_draft
      raise ActiveRecord::RecordNotFound, "No active draft found" unless draft

      expense_item = draft.confirm!
      assistant_message = @thread.messages.create!(
        role: AiMessage::ROLE_ASSISTANT,
        content: "Done. I saved #{expense_item.merchant} for $#{format('%.2f', expense_item.amount)}."
      )
      @thread.update!(status: AiThread::STATUS_CLOSED, last_message_at: assistant_message.created_at)
      render json: thread_detail_payload(@thread.reload)
    end

    def discard
      draft = @thread.active_draft
      draft&.soft_delete!

      assistant_message = @thread.messages.create!(
        role: AiMessage::ROLE_ASSISTANT,
        content: "Discarded this draft. Start a new one whenever you're ready."
      )
      @thread.update!(status: AiThread::STATUS_CLOSED, last_message_at: assistant_message.created_at)
      render json: thread_detail_payload(@thread.reload)
    end

    def link_expense
      draft = @thread.active_draft || @thread.expense_entry_drafts.where(status: ExpenseEntryDraft::STATUS_READY).order(updated_at: :desc).first
      raise ActiveRecord::RecordNotFound, "No draft found for this thread" unless draft

      expense_item = current_ledger.expense_items.active.find(link_expense_params[:expense_item_id])
      draft.attach_to_expense_item!(expense_item)
      assistant_message = @thread.messages.create!(
        role: AiMessage::ROLE_ASSISTANT,
        content: "Saved your edited expense. You can come back here if you want to keep chatting."
      )
      @thread.update!(status: AiThread::STATUS_CLOSED, last_message_at: assistant_message.created_at)
      render json: thread_detail_payload(@thread.reload)
    end

    private

    def link_expense_params
      params.require(:draft).permit(:expense_item_id)
    end

    def set_thread
      @thread = current_ledger.ai_threads.find_by!(id: params[:id], user: current_user)
    end
  end
end
