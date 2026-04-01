Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  scope module: :api do
    post "auth/google", to: "auth#google"
    get "auth/me", to: "auth#show"
    get "auth/session", to: "auth#show"
    delete "auth/logout", to: "auth#logout"

    resources :ledgers, only: [ :index, :show, :create, :update, :destroy ] do
      post "default", on: :member
      resources :members, controller: "ledger_members", only: [ :index, :create, :destroy ]

      resources :expense_categories, except: [ :new, :edit ]
      resources :expense_collections, except: [ :new, :edit ]
      resources :expense_items, except: [ :new, :edit ]

      get "summary/monthly", to: "summaries#monthly"
      get "expenses/combined_list", to: "expenses#combined_list"
    end
  end

  root "home#index"
end
