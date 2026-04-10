module Api
  class ExpenseCategoriesController < BaseController
    before_action :require_current_ledger!

    def index
      categories = visible_categories.sort_by { |category| [ category.global? ? 0 : 1, category.name.downcase ] }
      render json: { categories: categories.map { |category| category_payload(category) } }
    end

    def show
      category = visible_categories.find(params[:id])
      render json: { category: category_payload(category) }
    end

    def create
      category = manageable_categories.create!(
        create_category_params.merge(
          user: current_user,
          ledger: current_ledger,
          scope_kind: ExpenseCategory::SCOPE_CUSTOM
        )
      )
      render json: { category: category_payload(category) }, status: :created
    end

    def update
      category = manageable_categories.find(params[:id])
      category.update!(update_category_params)
      render json: { category: category_payload(category) }
    end

    def destroy
      category = manageable_categories.find(params[:id])
      category.soft_delete!
      head :no_content
    end

    private

    def visible_categories
      ExpenseCategory.active.for_ledger(current_ledger)
    end

    def manageable_categories
      current_ledger.expense_categories.active.custom_scope
    end

    def create_category_params
      params.require(:expense_category).permit(:name, :icon)
    end

    def update_category_params
      params.require(:expense_category).permit(:icon)
    end

    def category_payload(category)
      {
        id: category.id,
        name: category.name,
        icon: category.icon,
        scope_kind: category.scope_kind
      }
    end
  end
end
