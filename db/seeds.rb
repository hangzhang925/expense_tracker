demo_user = User.find_or_create_by!(email: "demo@example.com", google_sub: "dev-demo@example.com") do |user|
  user.name = "Demo User"
end

food = demo_user.expense_categories.find_or_create_by!(name: "Food") do |category|
  category.icon = "utensils"
end

travel = demo_user.expense_categories.find_or_create_by!(name: "Travel") do |category|
  category.icon = "plane"
end

trip = demo_user.expense_collections.find_or_create_by!(name: "Tokyo Trip") do |collection|
  collection.expense_category = travel
end

demo_user.expense_items.find_or_create_by!(name: "Sushi Lunch", expense_date: Date.current - 1.day) do |item|
  item.amount = 24.50
  item.notes = "Quick lunch near the station"
  item.expense_category = food
  item.metadata = { source: "seed" }
end

demo_user.expense_items.find_or_create_by!(name: "Narita Express", expense_date: Date.current - 3.days) do |item|
  item.amount = 58.00
  item.notes = "Airport train"
  item.expense_category = travel
  item.expense_collection = trip
  item.metadata = { source: "seed" }
end

demo_user.expense_items.find_or_create_by!(name: "Hotel Check-in", expense_date: Date.current - 2.days) do |item|
  item.amount = 189.00
  item.notes = "Two nights"
  item.expense_category = travel
  item.expense_collection = trip
  item.metadata = { source: "seed" }
end

Collections::RecalculateTotals.call(trip.id)
