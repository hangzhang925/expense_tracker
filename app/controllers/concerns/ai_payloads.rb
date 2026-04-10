module AiPayloads
  private

  def thread_payload(thread)
    draft = thread.active_draft || thread.expense_entry_drafts.order(updated_at: :desc).first
    {
      id: thread.id,
      title: thread.title,
      status: thread.status,
      last_message_at: thread.last_message_at,
      last_message_preview: thread.messages.where(role: [ AiMessage::ROLE_USER, AiMessage::ROLE_ASSISTANT ]).last&.content.to_s.first(120),
      draft: draft_payload(draft)
    }
  end

  def thread_detail_payload(thread)
    {
      ai_thread: thread_payload(thread),
      messages: thread.messages.includes(attachments_attachments: :blob).map { |message| message_payload(message) },
      draft: draft_payload(thread.active_draft || thread.expense_entry_drafts.order(updated_at: :desc).first)
    }
  end

  def message_payload(message)
    {
      id: message.id,
      role: message.role,
      content: message.content,
      status: message.status,
      tool_name: message.tool_name,
      tool_payload: message.tool_payload,
      attachments: message.attachments.map do |attachment|
        {
          id: attachment.id,
          filename: attachment.filename.to_s,
          content_type: attachment.blob.content_type,
          url: rails_blob_path(attachment, only_path: true)
        }
      end,
      created_at: message.created_at
    }
  end

  def draft_payload(draft)
    return nil unless draft

    {
      id: draft.id,
      merchant_name: draft.merchant_name,
      amount: draft.amount && format("%.2f", draft.amount),
      expense_date: draft.expense_date,
      status: draft.status,
      notes: draft.notes,
      needs_receipt: draft.needs_receipt,
      has_receipt: draft.has_receipt,
      expense_category_id: draft.expense_category_id,
      expense_collection_id: draft.expense_collection_id,
      category: draft.expense_category && {
        id: draft.expense_category.id,
        name: draft.expense_category.name,
        icon: draft.expense_category.icon,
        scope_kind: draft.expense_category.scope_kind
      },
      collection: draft.expense_collection && {
        id: draft.expense_collection.id,
        name: draft.expense_collection.name
      },
      receipt_urls: draft.receipts.map { |receipt| rails_blob_path(receipt, only_path: true) },
      confirmed_expense_item_id: draft.confirmed_expense_item_id
    }
  end
end
