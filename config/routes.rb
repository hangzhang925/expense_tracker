Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  scope module: :api do
    post "auth/google", to: "auth#google"
    get "auth/me", to: "auth#show"
    get "auth/session", to: "auth#show"
    patch "auth/profile", to: "auth#update"
    delete "auth/logout", to: "auth#logout"

    resources :ledgers, only: [ :index, :show, :create, :update, :destroy ] do
      get "validate_name", on: :collection
      post "default", on: :member
      resources :members, controller: "ledger_members", only: [ :index, :create, :destroy ]

      resources :expense_categories, except: [ :new, :edit ]
      resources :expense_collections, except: [ :new, :edit ]
      resources :expense_items, except: [ :new, :edit ] do
        get "merchant_suggestions", on: :collection
      end
      resources :ai_threads, only: [ :index, :show, :create ] do
        post "confirm", on: :member
        post "discard", on: :member
        post "link_expense", on: :member
        resources :messages, controller: "ai_messages", only: [ :create ]
      end

      get "summary/monthly", to: "summaries#monthly"
      get "expenses/combined_list", to: "expenses#combined_list"
    end

    get "ledgers/:ledger_id/analytics/summary_overview", to: "analytics#summary_overview"
    get "ledgers/:ledger_id/analytics/spending_trend", to: "analytics#spending_trend"
    get "ledgers/:ledger_id/analytics/category_breakdown", to: "analytics#category_breakdown"
    get "ledgers/:ledger_id/analytics/filters", to: "analytics#filters"
    get "users/lookup", to: "users#lookup"
  end

  root "home#index"
  get "*path", to: "home#index", constraints: ->(request) { request.format.html? }
end
