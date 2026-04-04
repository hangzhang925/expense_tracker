module Analytics
  class CategoryBreakdownQuery
    def initialize(ledger:, period:, category_id: nil)
      @ledger = ledger
      @period = period
      @category_id = category_id.presence&.to_i
    end

    def call
      rows = items_scope.joins(:expense_category)
        .group("expense_categories.id", "expense_categories.name", "expense_categories.icon")
        .sum(:amount)

      total_amount = rows.values.sum

      {
        period: period.to_h,
        total: format_amount(total_amount),
        categories: rows.map do |(id, name, icon), total|
          {
            category_id: id,
            name:,
            icon:,
            total: format_amount(total),
            percentage: total_amount.zero? ? 0.0 : ((total / total_amount) * 100).round(1)
          }
        end.sort_by { |entry| -entry[:total].to_f }
      }
    end

    private

    attr_reader :ledger, :period, :category_id

    def items_scope
      scope = ledger.expense_items.active.where(expense_date: period.range_start..period.range_end)
      scope = scope.where(expense_category_id: category_id) if category_id
      scope
    end

    def format_amount(amount)
      format("%.2f", amount)
    end
  end
end
