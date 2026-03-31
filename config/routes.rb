Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  scope module: :api do
    post "auth/google", to: "auth#google"
    get "auth/me", to: "auth#show"
    get "auth/session", to: "auth#show"
    delete "auth/logout", to: "auth#logout"

    resources :expense_categories, except: [ :new, :edit ]
    resources :expense_collections, except: [ :new, :edit ]
    resources :expense_items, except: [ :new, :edit ]

    get "summary/monthly", to: "summaries#monthly"
    get "expenses/combined_list", to: "expenses#combined_list"
  end

  root "home#index"
end
