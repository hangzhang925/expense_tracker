module Analytics
  class SummaryOverviewQuery
    def initialize(ledger:, period:, category_id: nil)
      @ledger = ledger
      @period = period
      @category_id = category_id.presence&.to_i
    end

    def call
      scoped_items = items_scope

      {
        period: period.to_h,
        totals: {
          expense: format_amount(scoped_items.sum(:amount)),
          items_count: scoped_items.count,
          groups_count: collections_scope.count
        }
      }
    end

    private

    attr_reader :ledger, :period, :category_id

    def items_scope
      scope = ledger.expense_items.active.where(expense_date: period.range_start..period.range_end)
      scope = scope.where(expense_category_id: category_id) if category_id
      scope
    end

    def collections_scope
      scope = ledger.expense_collections.active
      scope = scope.where(expense_category_id: category_id) if category_id
      scope.where(
        "COALESCE(end_date, start_date, DATE(created_at)) BETWEEN ? AND ?",
        period.range_start,
        period.range_end
      )
    end

    def format_amount(amount)
      format("%.2f", amount)
    end
  end
end
