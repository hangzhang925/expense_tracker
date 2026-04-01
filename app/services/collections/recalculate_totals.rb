module Collections
  class RecalculateTotals
    def self.call(collection_id)
      new(collection_id).call
    end

    def initialize(collection_id)
      @collection_id = collection_id
    end

    def call
      collection = ExpenseCollection.active.find_by(id: @collection_id)
      return unless collection

      scope = collection.expense_items.active

      collection.update_columns(
        total: scope.sum(:amount),
        start_date: scope.minimum(:expense_date),
        end_date: scope.maximum(:expense_date),
        updated_at: Time.current
      )
    end
  end
end
