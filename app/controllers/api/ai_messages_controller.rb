module Api
  class AiMessagesController < BaseController
    include AiPayloads

    rescue_from Ai::OpenaiPlanner::ConnectionError, with: :render_ai_connection_error

    before_action :require_current_ledger!
    before_action :set_thread

    def create
      user_message = @thread.messages.build(
        role: AiMessage::ROLE_USER,
        content: message_params[:content].to_s,
        status: AiMessage::STATUS_COMPLETED
      )
      attach_attachments(user_message)
      user_message.save!

      Ai::ProcessMessage.call(thread: @thread, user_message:)

      render json: {
        ai_thread: thread_payload(@thread.reload),
        messages: @thread.messages.includes(attachments_attachments: :blob).map { |message| message_payload(message) },
        draft: draft_payload(@thread.active_draft || @thread.expense_entry_drafts.order(updated_at: :desc).first)
      }
    end

    private

    def set_thread
      @thread = current_ledger.ai_threads.find_by!(id: params[:ai_thread_id], user: current_user)
    end

    def message_params
      params.fetch(:message, {}).permit(:content, attachments: [])
    end

    def attach_attachments(message)
      uploads = params.dig(:message, :attachments) || []
      return if uploads.blank?

      message.attachments.attach(Array.wrap(uploads))
    end

    def render_ai_connection_error(exception)
      render_error(exception.message.presence || "Unable to connect to AI model", :service_unavailable)
    end
  end
end
