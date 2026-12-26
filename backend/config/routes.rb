Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    resources :transactions, only: %i[index show create update destroy]
    resources :categories, only: %i[index create update]
    resource :summary, only: :show
  end
end
