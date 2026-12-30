require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
# require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Kakeibo
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # 「今日」を日本の日付で判定する
    config.time_zone = "Tokyo"
    # config.eager_load_paths << Rails.root.join("extras")

    # Only loads a smaller set of middleware suitable for API only apps.
    # Middleware like session, flash, cookies can be added back manually.
    # Skip views, helpers and assets when generating a new resource.
    config.api_only = true
    # ログインの状態は Cookie で持つ
    config.middleware.use ActionDispatch::Cookies

    # 確認コードなどのメール。開発では mail コンテナ(Mailpit)に届く
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.raise_delivery_errors = true
    # 本文に確認コードが入るため、ログに残さない
    config.action_mailer.logger = nil
    config.action_mailer.smtp_settings = {
      address: ENV.fetch("SMTP_ADDRESS", "mail"),
      port: ENV.fetch("SMTP_PORT", "1025").to_i,
      user_name: ENV["SMTP_USER"].presence,
      password: ENV["SMTP_PASSWORD"].presence,
      authentication: (ENV["SMTP_USER"].present? ? :plain : nil),
      enable_starttls_auto: true,
      open_timeout: 5,
      read_timeout: 10
    }.compact
  end
end
