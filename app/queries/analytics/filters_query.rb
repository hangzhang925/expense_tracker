module Analytics
  class FiltersQuery
    def initialize(ledger:)
      @ledger = ledger
    end

    def call
      categories = ExpenseCategory.active.for_ledger(ledger).sort_by { |category| [ category.global? ? 0 : 1, category.name.downcase ] }

      {
        categories: [ { id: nil, name: "All categories", icon: nil } ] +
          categories.map do |category|
            {
              id: category.id,
              name: category.name,
              icon: category.icon
            }
          end,
        compare_options: [
          { value: "none", label: "No comparison" },
          { value: "last_month", label: "Compare with last month" },
          { value: "last_3_months", label: "Compare with last 3 months" }
        ],
        trend_windows: [
          { value: 6, label: "Last 6 months" },
          { value: 12, label: "Last 12 months" }
        ]
      }
    end

    private

    attr_reader :ledger
  end
end
