Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    post "signup" => "auth#signup"
    post "login" => "auth#login"
    post "logout" => "auth#logout"
    post "password_reset" => "auth#reset_password"

    resource :me, only: :show, controller: "me"
    put "me/password" => "me#password"
    post "me/email" => "me#email"
    post "me/withdraw" => "me#withdraw"
    post "email/verify" => "emails#verify"
    post "email/resend" => "emails#resend"
    post "me/recovery_code" => "me#recovery_code"

    post "backup/export" => "backups#export"
    post "backup/restore" => "backups#restore"

    resources :transactions, only: %i[index show create update destroy]
    resources :categories, only: %i[index create update]
    resource :summary, only: :show
    resource :balance, only: %i[show update]

    resource :lock, only: %i[show create update]
    post "lock/reset" => "locks#reset"
    post "unlock" => "locks#unlock"
    delete "unlock" => "locks#relock"
    resources :accounts, only: %i[index create update destroy] do
      resources :entries, only: %i[create update destroy], controller: "account_entries"
    end
  end
end
