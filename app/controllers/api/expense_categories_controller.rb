module Api
  class ExpenseCategoriesController < BaseController
    def index
      render json: { categories: current_user.expense_categories.order(:name).map { |category| category_payload(category) } }
    end

    def show
      category = current_user.expense_categories.find(params[:id])
      render json: { category: category_payload(category) }
    end

    def create
      category = current_user.expense_categories.create!(category_params)
      render json: { category: category_payload(category) }, status: :created
    end

    def update
      category = current_user.expense_categories.find(params[:id])
      category.update!(category_params)
      render json: { category: category_payload(category) }
    end

    def destroy
      category = current_user.expense_categories.find(params[:id])
      category.destroy!
      head :no_content
    rescue ActiveRecord::DeleteRestrictionError => error
      render_error(error.message, :unprocessable_entity)
    end

    private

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
