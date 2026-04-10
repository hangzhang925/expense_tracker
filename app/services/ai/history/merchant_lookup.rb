module Ai
  module History
    class MerchantLookup
      Match = Struct.new(:merchant_name, :expense_category, :sample_item_id, :match_count, keyword_init: true)

      def self.call(...)
        new(...).call
      end

      def initialize(ledger:, merchant_name:)
        @ledger = ledger
        @merchant_name = merchant_name.to_s.strip
      end

      def call
        return nil if @merchant_name.blank?

        matches = @ledger.expense_items.active
          .where("LOWER(expense_items.merchant) = ?", normalized_merchant)
          .includes(:expense_category)
          .order(updated_at: :desc)
          .limit(20)

        return nil if matches.empty?

        sample = matches.first
        category = matches.group_by(&:expense_category).max_by { |entry| entry.last.length }&.first

        Match.new(
          merchant_name: sample.merchant,
          expense_category: category,
          sample_item_id: sample.id,
          match_count: matches.length
        )
      end

      private

      def normalized_merchant
        @merchant_name.downcase
      end
    end
  end
end
