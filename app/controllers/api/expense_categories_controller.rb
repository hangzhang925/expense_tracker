module Api
  class ExpenseCategoriesController < BaseController
    before_action :require_current_ledger!

    def index
      render json: { categories: scoped_categories.order(:name).map { |category| category_payload(category) } }
    end

    def show
      category = scoped_categories.find(params[:id])
      render json: { category: category_payload(category) }
    end

    def create
      category = scoped_categories.create!(category_params.merge(user: current_user))
      render json: { category: category_payload(category) }, status: :created
    end

    def update
      category = scoped_categories.find(params[:id])
      category.update!(category_params)
      render json: { category: category_payload(category) }
    end

    def destroy
      category = scoped_categories.find(params[:id])
      category.soft_delete!
      head :no_content
    end

    private

    def scoped_categories
      current_ledger.expense_categories.active
    end

    def category_params
      params.require(:expense_category).permit(:name, :icon)
    end

    def category_payload(category)
      {
        id: category.id,
        name: category.name,
        icon: category.icon
      }
    end
  end
end
