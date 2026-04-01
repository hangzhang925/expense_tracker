module Api
  class SummariesController < BaseController
    before_action :require_current_ledger!

    def monthly
      month = params.fetch(:month, Date.current.strftime("%Y-%m"))
      month_start = Date.strptime("#{month}-01", "%Y-%m-%d")
      month_end = month_start.end_of_month
      items = current_ledger.expense_items.active.includes(:expense_category).where(expense_date: month_start..month_end)
      total_amount = items.sum(:amount)

      categories = items.group_by(&:expense_category).map do |category, category_items|
        category_total = category_items.sum(&:amount)
        {
          category_id: category.id,
          name: category.name,
          icon: category.icon,
          total: format_amount(category_total),
          percentage: total_amount.zero? ? 0.0 : ((category_total / total_amount) * 100).round(2)
        }
      end.sort_by { |entry| -entry[:total].to_f }

      render json: {
        month:,
        ledger_id: current_ledger.id,
        currency: "USD",
        total: format_amount(total_amount),
        categories:
      }
    rescue KeyError, ArgumentError
      render_error("month must be in YYYY-MM format", :unprocessable_entity)
    end

    private

    def format_amount(amount)
      format("%.2f", amount)
    end
  end
end
