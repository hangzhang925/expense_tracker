module Api
  class ExpensesController < BaseController
    DEFAULT_PER_PAGE = 20

    before_action :require_current_ledger!

    def combined_list
      items = normalized_records
      page = params.fetch(:page, 1).to_i
      per_page = params.fetch(:per_page, DEFAULT_PER_PAGE).to_i.clamp(1, 100)
      offset = (page - 1) * per_page
      paged_items = items.slice(offset, per_page) || []

      render json: {
        page:,
        has_next_page: offset + per_page < items.length,
        items: paged_items
      }
    end

    private

    def normalized_records
      records = collection_records + standalone_item_records
      records = apply_category_filter(records)
      records = apply_search(records)
      sort_records(records)
    end

    def collection_records
      current_ledger.expense_collections.active.includes(:user, :expense_category, expense_items: [ :user, :expense_category ]).map do |collection|
        active_items = collection.expense_items.active.sort_by(&:expense_date).reverse
        item_count = active_items.length
        {
          record_type: "collection",
          id: collection.id,
          title: collection.name,
          amount: format_amount(collection.total),
          date: collection.display_date,
          sort_amount: collection.total.to_d,
          category: category_payload(collection.expense_category),
          user: user_payload(collection.user),
          subtitle: "#{item_count} item#{'s' unless item_count == 1}",
          expense_items: active_items.map do |item|
            {
              id: item.id,
              merchant: item.merchant,
              amount: format_amount(item.amount),
              expense_date: item.expense_date,
              expense_collection_id: collection.id,
              notes: item.notes,
              category: category_payload(item.expense_category),
              user: user_payload(item.user)
            }
          end
        }
      end
    end

    def standalone_item_records
      current_ledger.expense_items.active.where(expense_collection_id: nil).includes(:user, :expense_category).map do |item|
        {
          record_type: "item",
          id: item.id,
          title: item.merchant,
          merchant: item.merchant,
          amount: format_amount(item.amount),
          date: item.expense_date,
          sort_amount: item.amount.to_d,
          category: category_payload(item.expense_category),
          notes: item.notes,
          user: user_payload(item.user)
        }
      end
    end

    def apply_search(records)
      search = params[:search].to_s.strip.downcase
      return records if search.blank?

      records.select do |record|
        [
          record[:title],
          record[:merchant],
          record[:notes],
          record[:subtitle]
        ].compact.any? { |value| value.to_s.downcase.include?(search) }
      end
    end

    def apply_category_filter(records)
      category_id = params[:category_id].presence&.to_i
      return records unless category_id

      records.select { |record| record.dig(:category, :id) == category_id }
    end

    def sort_records(records)
      case params[:sort]
      when "amount_asc"
        records.sort_by { |record| [ record[:sort_amount], -record[:date].jd ] }
      when "amount_desc"
        records.sort_by { |record| [ -record[:sort_amount], -record[:date].jd ] }
      when "date_asc"
        records.sort_by { |record| [ record[:date], record[:title] ] }
      else
        records.sort_by { |record| [ -record[:date].jd, record[:title] ] }
      end.map { |record| record.except(:sort_amount) }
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
