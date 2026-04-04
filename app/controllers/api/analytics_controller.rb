module Api
  class AnalyticsController < BaseController
    before_action :require_current_ledger!

    def summary_overview
      period = build_period
      render json: Analytics::SummaryOverviewQuery.new(
        ledger: current_ledger,
        period:,
        category_id: params[:category_id]
      ).call
    end

    def spending_trend
      render json: Analytics::SpendingTrendQuery.new(
        ledger: current_ledger,
        anchor_month: params[:anchor_month],
        months: params.fetch(:months, 6),
        category_id: params[:category_id],
        compare: params[:compare]
      ).call
    end

    def category_breakdown
      period = build_period
      render json: Analytics::CategoryBreakdownQuery.new(
        ledger: current_ledger,
        period:,
        category_id: params[:category_id]
      ).call
    end

    def filters
      render json: Analytics::FiltersQuery.new(ledger: current_ledger).call
    end

    private

    def build_period
      Analytics::Period.new(
        type: params[:period_type],
        anchor_month: params[:anchor_month] || params[:month],
        start_date: params[:start_date],
        end_date: params[:end_date]
      )
    end
  rescue ArgumentError => error
    render_error(error.message, :unprocessable_entity)
  end
end
