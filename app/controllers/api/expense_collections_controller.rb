module Api
  class ExpenseCollectionsController < BaseController
    before_action :require_current_ledger!

    def index
      collections = scoped_collections.includes(:user, :expense_category).order(updated_at: :desc)
      render json: { collections: collections.map { |collection| collection_payload(collection) } }
    end

    def show
      collection = scoped_collections.includes(:user, expense_items: [ :user, :expense_category, :receipts_attachments => :blob ]).find(params[:id])
      render json: {
        collection: collection_payload(collection).merge(
          expense_items: collection.expense_items.active.order(expense_date: :desc).map { |item| item_payload(item) }
        )
      }
    end

    def create
      collection = scoped_collections.create!(collection_params.merge(user: current_user))
      render json: { collection: collection_payload(collection) }, status: :created
    end

    def update
      collection = scoped_collections.find(params[:id])
      collection.update!(collection_params)
      render json: { collection: collection_payload(collection) }
    end

    def destroy
      collection = scoped_collections.find(params[:id])
      collection.soft_delete!
      render json: { collection: collection_payload(collection) }
    end

    private

    def scoped_collections
      current_ledger.expense_collections.active
    end

    def collection_params
      params.require(:expense_collection).permit(:name, :notes, :expense_category_id)
    end

    def collection_payload(collection)
      {
        id: collection.id,
        name: collection.name,
        notes: collection.notes,
        start_date: collection.start_date,
        end_date: collection.end_date,
        total: format_amount(collection.total),
        expense_category_id: collection.expense_category_id,
        category: category_payload(collection.expense_category),
        user: user_payload(collection.user),
        items_count: collection.expense_items.active.count
      }
    end

    def item_payload(item)
      {
        id: item.id,
        merchant: item.merchant,
        amount: format_amount(item.amount),
        expense_date: item.expense_date,
        notes: item.notes,
        metadata: item.metadata,
        category: category_payload(item.expense_category),
        user: user_payload(item.user),
        receipt_urls: item.receipt_urls
      }
    end

    def category_payload(category)
      return nil unless category

      {
        id: category.id,
        name: category.name,
        icon: category.icon,
        scope_kind: category.scope_kind
      }
    end

    def format_amount(amount)
      format("%.2f", amount)
    end
  end
end
