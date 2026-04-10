module Api
  class ExpenseItemsController < BaseController
    before_action :require_current_ledger!

    def index
      items = scoped_items.includes(:user, :expense_category, :expense_collection, receipts_attachments: :blob).order(expense_date: :desc)
      render json: { expense_items: items.map { |item| item_payload(item) } }
    end

    def show
      item = scoped_items.includes(:user, :expense_category, :expense_collection, receipts_attachments: :blob).find(params[:id])
      render json: { expense_item: item_payload(item) }
    end

    def merchant_suggestions
      category_id = params[:expense_category_id].presence&.to_i
      suggestions = scoped_items
        .where(expense_category_id: category_id)
        .where("expense_date >= ?", 2.months.ago.to_date)
        .where.not(merchant: [ nil, "" ])

      if params[:query].present?
        normalized_query = ActiveRecord::Base.sanitize_sql_like(params[:query].to_s.strip.downcase)
        suggestions = suggestions.where("LOWER(expense_items.merchant) LIKE ?", "#{normalized_query}%")
      end

      merchants = suggestions
        .group(:merchant)
        .select("expense_items.merchant, MAX(expense_items.expense_date) AS recent_expense_date, COUNT(*) AS usage_count")
        .order(Arel.sql("recent_expense_date DESC, usage_count DESC, expense_items.merchant ASC"))
        .limit(8)

      render json: {
        merchants: merchants.map do |entry|
          {
            merchant: entry.merchant,
            usage_count: entry.attributes["usage_count"].to_i
          }
        end
      }
    end

    def create
      item = scoped_items.new(item_params.merge(user: current_user))
      attach_receipts(item)
      item.save!
      render json: { expense_item: item_payload(item) }, status: :created
    end

    def update
      item = scoped_items.find(params[:id])
      item.assign_attributes(item_params)
      attach_receipts(item)
      item.save!
      render json: { expense_item: item_payload(item) }
    end

    def destroy
      item = scoped_items.find(params[:id])
      item.soft_delete!
      head :no_content
    end

    private

    def scoped_items
      current_ledger.expense_items.active
    end

    def item_params
      permitted = params.require(:expense_item).permit(
        :merchant,
        :amount,
        :expense_date,
        :notes,
        :expense_category_id,
        :expense_collection_id,
        metadata: {}
      )
      permitted[:expense_collection_id] = nil if permitted[:expense_collection_id].blank?
      permitted
    end

    def attach_receipts(item)
      uploads = params.dig(:expense_item, :receipts) || Array.wrap(params.dig(:expense_item, :receipt)).compact
      return if uploads.blank?

      item.receipts.attach(uploads)
    end

    def item_payload(item)
      {
        id: item.id,
        merchant: item.merchant,
        amount: format_amount(item.amount),
        expense_date: item.expense_date,
        notes: item.notes,
        metadata: item.metadata,
        expense_collection_id: item.expense_collection_id,
        expense_category_id: item.expense_category_id,
        collection: item.expense_collection ? {
          id: item.expense_collection.id,
          name: item.expense_collection.name
        } : nil,
        category: {
          id: item.expense_category.id,
          name: item.expense_category.name,
          icon: item.expense_category.icon,
          scope_kind: item.expense_category.scope_kind
        },
        user: user_payload(item.user),
        receipt_urls: item.receipt_urls
      }
    end

    def format_amount(amount)
      format("%.2f", amount)
    end
  end
end
