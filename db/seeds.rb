demo_user = User.find_or_initialize_by(login_type: "google", identifier: "dev-demo@example.com")
demo_user.email = "demo@example.com"
demo_user.name = "Demo User"
demo_user.status = SoftDeletable::STATUS_ACTIVE
demo_user.save!

ledger = demo_user.default_ledger || demo_user.ensure_personal_ledger!
ledger.update!(name: "Personal Ledger")
demo_user.ensure_default_membership!

food = ledger.expense_categories.active.find_or_create_by!(name: "Food") do |category|
  category.icon = "utensils"
  category.user = demo_user
end

travel = ledger.expense_categories.active.find_or_create_by!(name: "Travel") do |category|
  category.icon = "plane"
  category.user = demo_user
end

trip = ledger.expense_collections.active.find_or_create_by!(name: "Tokyo Trip") do |collection|
  collection.user = demo_user
  collection.expense_category = travel
end

ledger.expense_items.active.find_or_create_by!(name: "Sushi Lunch", expense_date: Date.current - 1.day) do |item|
  item.user = demo_user
  item.amount = 24.50
  item.notes = "Quick lunch near the station"
  item.expense_category = food
  item.metadata = { source: "seed" }
end

ledger.expense_items.active.find_or_create_by!(name: "Narita Express", expense_date: Date.current - 3.days) do |item|
  item.user = demo_user
  item.amount = 58.00
  item.notes = "Airport train"
  item.expense_category = travel
  item.expense_collection = trip
  item.metadata = { source: "seed" }
end

ledger.expense_items.active.find_or_create_by!(name: "Hotel Check-in", expense_date: Date.current - 2.days) do |item|
  item.user = demo_user
  item.amount = 189.00
  item.notes = "Two nights"
  item.expense_category = travel
  item.expense_collection = trip
  item.metadata = { source: "seed" }
end

Collections::RecalculateTotals.call(trip.id)
