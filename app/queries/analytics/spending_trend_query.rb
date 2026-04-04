module Analytics
  class SpendingTrendQuery
    SUPPORTED_COMPARE = %w[none last_month last_3_months].freeze

    def initialize(ledger:, anchor_month:, months:, category_id: nil, compare: "none")
      @ledger = ledger
      @anchor_month = anchor_month.presence || Date.current.strftime("%Y-%m")
      @months = months.to_i.clamp(1, 24)
      @category_id = category_id.presence&.to_i
      @compare = SUPPORTED_COMPARE.include?(compare.to_s) ? compare.to_s : "none"
    end

    def call
      current_months = month_sequence(anchor_date, months)

      {
        granularity: "month",
        range: {
          start_month: current_months.first.strftime("%Y-%m"),
          end_month: current_months.last.strftime("%Y-%m")
        },
        series: [series_payload("current", "Current range", current_months), compare_series_payload].compact
      }
    end

    private

    attr_reader :ledger, :anchor_month, :months, :category_id, :compare

    def anchor_date
      @anchor_date ||= Date.strptime("#{anchor_month}-01", "%Y-%m-%d")
    rescue ArgumentError
      raise ArgumentError, "anchor_month must be in YYYY-MM format"
    end

    def month_sequence(end_month, count)
      start_month = end_month << (count - 1)
      (0...count).map { |offset| start_month >> offset }
    end

    def compare_series_payload
      return nil if compare == "none"

      compare_months =
        case compare
        when "last_month"
          month_sequence(anchor_date << 1, months)
        when "last_3_months"
          month_sequence(anchor_date << 3, months)
        end

      label =
        case compare
        when "last_month" then "Previous month window"
        when "last_3_months" then "Previous 3-month window"
        end

      series_payload("compare", label, compare_months)
    end

    def series_payload(key, label, months_list)
      points = spending_totals_by_month(months_list)

      {
        key:,
        label:,
        points: months_list.map do |date|
          month_key = date.strftime("%Y-%m")
          {
            month: month_key,
            total: format_amount(points.fetch(month_key, 0))
          }
        end
      }
    end

    def spending_totals_by_month(months_list)
      range_start = months_list.first.beginning_of_month
      range_end = months_list.last.end_of_month
      scope = ledger.expense_items.active.where(expense_date: range_start..range_end)
      scope = scope.where(expense_category_id: category_id) if category_id

      case ActiveRecord::Base.connection.adapter_name.downcase
      when /sqlite/
        scope.group("strftime('%Y-%m', expense_date)").sum(:amount)
      else
        scope.group("DATE_TRUNC('month', expense_date)")
          .sum(:amount)
          .transform_keys { |key| key.to_date.strftime("%Y-%m") }
      end
    end

    def format_amount(amount)
      format("%.2f", amount)
    end
  end
end
