Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    resources :transactions, only: %i[index show create update destroy]
    resources :categories, only: %i[index create update]
    resource :summary, only: :show
    resource :balance, only: %i[show update]

    resource :lock, only: %i[show create]
    post "unlock" => "locks#unlock"
    resources :accounts, only: %i[index create update destroy] do
      resources :entries, only: %i[create update destroy], controller: "account_entries"
    end
  end
end
