require "test_helper"

class AiThreadsFlowTest < ActionDispatch::IntegrationTest
  def with_stubbed_ai_planner
    original_call = Ai::OpenaiPlanner.method(:call)
    original_available = Ai::OpenaiPlanner.method(:available?)

    Ai::OpenaiPlanner.define_singleton_method(:call) do |**kwargs|
      Ai::LocalPlanner.call(**kwargs)
    end
    Ai::OpenaiPlanner.define_singleton_method(:available?) { true }
    yield
  ensure
    Ai::OpenaiPlanner.define_singleton_method(:call, original_call)
    Ai::OpenaiPlanner.define_singleton_method(:available?, original_available)
  end

  def with_failing_ai_planner
    original_call = Ai::OpenaiPlanner.method(:call)
    original_available = Ai::OpenaiPlanner.method(:available?)
    error_message = "You exceeded your current quota, please check your plan and billing details."

    Ai::OpenaiPlanner.define_singleton_method(:call) do |**_kwargs|
      raise Ai::OpenaiPlanner::ConnectionError, error_message
    end
    Ai::OpenaiPlanner.define_singleton_method(:available?) { false }
    yield
  ensure
    Ai::OpenaiPlanner.define_singleton_method(:call, original_call)
    Ai::OpenaiPlanner.define_singleton_method(:available?, original_available)
  end

  setup do
    @user = create_user_with_ledger(email: "ai@example.com", name: "AI User")
    @ledger = @user.default_ledger
    @household = @user.expense_categories.create!(name: "Household", icon: "home", ledger: @ledger)
    @food = @user.expense_categories.create!(name: "Food", icon: "utensils", ledger: @ledger)

    sign_in_as(@user)
    assert_response :success
  end

  test "creates a ready draft from threaded AI messages and saves on confirm" do
    with_stubbed_ai_planner do
      post "/ledgers/#{@ledger.id}/ai_threads"

      assert_response :created
      thread_id = response.parsed_body.dig("ai_thread", "id")
      assert thread_id.present?

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/messages", params: {
        message: { content: "today I spent 50 at Costco" }
      }

      assert_response :success
      assert_equal "Costco", response.parsed_body.dig("draft", "merchant_name")
      assert_equal "50.00", response.parsed_body.dig("draft", "amount")
      assert_equal Date.current.iso8601, response.parsed_body.dig("draft", "expense_date")
      assert_equal "ready", response.parsed_body.dig("draft", "status")

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/messages", params: {
        message: { content: "Household, no receipt" }
      }

      assert_response :success
      refute_match(/receipt/i, response.parsed_body["messages"].last["content"])
      assert_equal "ready", response.parsed_body.dig("draft", "status")
      assert_equal false, response.parsed_body.dig("draft", "has_receipt")
      assert_nil response.parsed_body.dig("draft", "confirmed_expense_item_id")

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/confirm"

      assert_response :success
      assert_equal "closed", response.parsed_body.dig("ai_thread", "status")
      assert_equal "confirmed", response.parsed_body.dig("draft", "status")
      expense_item_id = response.parsed_body.dig("draft", "confirmed_expense_item_id")
      assert expense_item_id.present?

      expense_item = ExpenseItem.find(expense_item_id)
      assert_equal "Costco", expense_item.merchant
      assert_equal @household.id, expense_item.expense_category_id
      assert_equal BigDecimal("50.0"), expense_item.amount
    end
  end

  test "uses merchant history to auto-fill category and prepare a save-ready draft" do
    with_stubbed_ai_planner do
      @user.expense_items.create!(
        merchant: "Costco",
        amount: 80,
        expense_date: Date.current - 1.day,
        ledger: @ledger,
        expense_category: @household
      )

      post "/ledgers/#{@ledger.id}/ai_threads"
      assert_response :created
      thread_id = response.parsed_body.dig("ai_thread", "id")

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/messages", params: {
        message: { content: "Costco 50 no receipt" }
      }

      assert_response :success
      assert_equal "Costco", response.parsed_body.dig("draft", "merchant_name")
      assert_equal @household.id, response.parsed_body.dig("draft", "expense_category_id")
      assert_equal "ready", response.parsed_body.dig("draft", "status")
      assert_match(/ready to save/i, response.parsed_body["messages"].last["content"])
    end
  end

  test "discarding a draft soft deletes it and closes the thread" do
    with_stubbed_ai_planner do
      post "/ledgers/#{@ledger.id}/ai_threads"
      assert_response :created
      thread_id = response.parsed_body.dig("ai_thread", "id")

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/messages", params: {
        message: { content: "today I spent 50 at Costco" }
      }
      assert_response :success

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/discard"

      assert_response :success
      assert_equal "closed", response.parsed_body.dig("ai_thread", "status")

      draft = ExpenseEntryDraft.where(ai_thread_id: thread_id).order(created_at: :desc).first
      assert_equal ExpenseEntryDraft::STATUS_DELETED, draft.status
    end
  end

  test "understands chinese costco message and avoids unrelated collection guesses" do
    with_stubbed_ai_planner do
      @user.expense_categories.create!(name: "Grocery", icon: "tag", ledger: @ledger)
      @ledger.expense_collections.create!(name: "Bring snacks", ledger: @ledger, user: @user)

      post "/ledgers/#{@ledger.id}/ai_threads"
      assert_response :created
      thread_id = response.parsed_body.dig("ai_thread", "id")

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/messages", params: {
        message: { content: "今天去Costco花了500" }
      }

      assert_response :success
      assert_equal "Costco", response.parsed_body.dig("draft", "merchant_name")
      assert_equal "500.00", response.parsed_body.dig("draft", "amount")
      assert_equal Date.current.iso8601, response.parsed_body.dig("draft", "expense_date")
      assert_equal "Grocery", response.parsed_body.dig("draft", "category", "name")
      assert_nil response.parsed_body.dig("draft", "expense_collection_id")
    end
  end

  test "message router can discard a draft from chat" do
    with_stubbed_ai_planner do
      post "/ledgers/#{@ledger.id}/ai_threads"
      assert_response :created
      thread_id = response.parsed_body.dig("ai_thread", "id")

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/messages", params: {
        message: { content: "today I spent 50 at Costco" }
      }
      assert_response :success

      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/messages", params: {
        message: { content: "把这个draft删了吧，我们记录个新的" }
      }

      assert_response :success
      assert_equal "closed", response.parsed_body.dig("ai_thread", "status")
      assert_match(/cleared that draft/i, response.parsed_body["messages"].last["content"])

      draft = ExpenseEntryDraft.where(ai_thread_id: thread_id).order(created_at: :desc).first
      assert_equal ExpenseEntryDraft::STATUS_DELETED, draft.status
    end
  end

  test "returns a clear error when the ai model is unavailable" do
    post "/ledgers/#{@ledger.id}/ai_threads"
    assert_response :created
    thread_id = response.parsed_body.dig("ai_thread", "id")

    with_failing_ai_planner do
      post "/ledgers/#{@ledger.id}/ai_threads/#{thread_id}/messages", params: {
        message: { content: "today I spent 20 at Costco" }
      }
    end

    assert_response :service_unavailable
    assert_equal "You exceeded your current quota, please check your plan and billing details.", response.parsed_body.dig("error", "message")
  end
end
