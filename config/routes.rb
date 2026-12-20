require "sidekiq/web"
require "sidekiq/cron/web"

Rails.application.routes.draw do
  root "marketing#index"

  resources :characters, controller: :character_registrations, as: :character_registrations, except: [:update] do
    resource :verify, controller: "character_registrations/verifications"

    post "refresh", to: "character_registrations#refresh"
  end

  namespace "developer" do
    resources :applications, controller: "client_apps" do
      member do
        get :transfer
        patch :transfer, action: :update_transfer
      end

      resources :oauth_clients, controller: "client_apps/oauth_clients", shallow: true do
        post "regenerate_secret", to: "client_apps/oauth_clients#regenerate", on: :member
      end

      resources :obo_authorizations, controller: "client_apps/obo_authorizations", only: %i[new create destroy],
                param: :azp_id

      resources :acls, controller: "client_apps/acls", only: %i[new create destroy]
    end

    resources :teams, controller: "teams" do
      delete :leave, on: :member

      resources :memberships, controller: "teams/memberships", only: %i[update destroy], param: :user_id
      resources :invite_links, controller: "teams/invite_links", shallow: true, param: :code,
                shallow_path: "teams", shallow_prefix: "team"

      get "join/:code", to: "teams/invite_links#accept_invite", on: :collection, as: :accept_invite
    end

    resource :onboarding, controller: "onboarding", only: [:show] do
      post "enable", to: "onboarding#enable"
    end

    get "docs", to: "developer_portal#docs"
  end

  # Top-level /certificates (UI + PKI infrastructure)
  resources :certificates, only: %i[index show] do
    member do
      post :revoke
      delete :destroy, as: :destroy if Rails.env.development?
    end

    collection do
      post :ocsp, controller: "certificates/ocsp", action: :respond
      # RFC 6960 §A.1: OCSP over HTTP GET - base64url-encoded DER in path
      get "ocsp/*encoded_request", controller: "certificates/ocsp", action: :respond_get, as: :ocsp_get
      resources :ca_certs, controller: "certificates/certificate_authorities", only: %i[index show], param: :slug,
path: "cas"
      resources :crls, controller: "certificates/crls", only: %i[show], param: :slug
      resource :request, controller: "certificates/requests", only: %i[new create], path_names: {new: ""}, as: :certificate_request

      get "why", to: "certificates#why"
    end
  end

  namespace "api" do
    namespace "v1" do
      resource :user, only: %i[show update] do
        get "jwt", to: "users#jwt"
      end

      resources :characters, param: :lodestone_id do
        post "verify", to: "characters#verify", on: :member
        delete "verify", to: "characters#unverify", on: :member
        get "jwt", to: "characters#jwt", on: :member
        get "lodestone", to: "characters#lodestone", on: :member
        post "refresh", to: "characters#refresh", on: :member
      end

      post "jwt/verify", to: "jwt#verify"
      get "jwt/jwks", to: "jwt#jwks"
      get "jwt/gen_jwt", to: "jwt#dummy_jwt"

      resources :certificates, only: %i[index show] do
        collection { post :request, to: "certificates#request_cert" }
        member     { post :revoke }
      end
    end
  end

  # Admin routes
  authenticate :user, ->(u) { u.admin? } do
    namespace "admin" do
      root to: "dashboard#index"

      resources :users, controller: "users" do
        delete :mfa,      on: :member, to: "users#destroy_mfa"
        delete "sessions/all", on: :member, to: "users#destroy_all_sessions", as: :all_sessions
        post :reset_password, on: :member, to: "users#send_password_reset"
        post :confirm,        on: :member, to: "users#confirm"
      end
      resources :characters, controller: "characters", param: :lodestone_id do
        post :refresh, on: :member
        resource :ban, controller: "character/character_bans"
      end

      resources :character_registrations, controller: "character_registrations" do
        post :verify, on: :member
        delete :verify, on: :member, to: "character_registrations#unverify"
      end

      resources :client_applications, controller: "client_applications"
      resources :jwt_keys, controller: "jwt_keys", only: %i[index show], param: :name
      resources :site_announcements, controller: "site_announcements", path: "announcements", except: :show

      mount Sidekiq::Web => "/sidekiq"
      mount Flipper::UI.app(Flipper) => "/flipper"
    end
  end

  scope path: "/legal", as: :legal, controller: :legal do
    get "/", to: "legal#index"
    get "terms", to: "legal#terms_of_service"
    get "privacy", to: "legal#privacy_policy"
    get "devagreement", to: "legal#developer_agreement"
    get "security", to: "legal#security_policy"
    get "moderation", to: "legal#moderation_policy"
    get "cert_issuance", to: "legal#cert_issuance_policy"
  end

  resource :health, only: [:show], controller: :health

  scope path: "/dynamic_assets", module: "dynamic_assets" do
    resources :webauthn_authenticators, only: [] do
      member do
        get :icon_dark
        get :icon_light
      end
    end
  end

  # static page routes
  get "/discord", to: "marketing#discord"
  get "/flarestone", to: "marketing#flarestone"
  post "/cat", to: "marketing#headpat", as: :marketing_cat
  get "/pulse", to: "marketing#pulse", as: :pulse
  # end static page routes

  if Rails.env.development? || (ENV["APP_ENV"].present? && ENV["APP_ENV"] != "production")
    get "/_debug/generate_exception", to: "debug#generate_exception"
    get "/_debug/teapot", to: "debug#teapot"
  end

  use_doorkeeper do
    controllers authorizations: "oauth/authorizations"
  end
  use_doorkeeper_device_authorization_grant do
    controller device_codes: "oauth/device_codes"
    controller device_authorizations: "oauth/device_authorizations"
  end
  get "/oauth/device/complete", to: "oauth/device_authorizations#complete", as: :oauth_device_authorizations_complete

  devise_for :users, path: "auth", only: [:omniauth_callbacks],
             controllers: {
               omniauth_callbacks: "users/omniauth_callbacks"
             }

  devise_scope :user do
    scope :auth do
      get "login", to: "users/sessions#new", as: :new_user_session
      post "login", to: "users/sessions#create", as: :user_session
      delete "logout", to: "users/sessions#destroy", as: :destroy_user_session

      get "register", to: "users/registrations#new", as: :new_user_registration
      post "register", to: "users/registrations#create", as: :user_registration
      delete "register", to: "users/registrations#destroy", as: :cancel_user_registration
      get "register/post_signup", to: "users/registrations#post_signup", as: :user_post_registration
      get "register/confirm", to: "users/confirmations#show", as: :user_confirmation
      post "register/confirm", to: "users/confirmations#one_click", as: :user_one_click_confirmation

      get "recovery", to: "users/recovery#new", as: :begin_user_recovery
      post "recovery", to: "users/recovery#create", as: :user_recovery

      get "recovery/password", to: "users/passwords#edit", as: :reset_user_password
      put "recovery/password", to: "users/passwords#update"
    end

    scope "users" do
      # TODO: Remove eventually. Deprecated routes that might still be active via emails.

      get "password/edit", to: "users/passwords#edit"
      get "confirmation", to: "users/confirmations#show"
    end

    resource :profile, as: "user", only: %i[update destroy], controller: "users/registrations" do
      get "/", to: "users/registrations#edit", as: :edit

      delete "sessions/all",         to: "users/sessions#destroy_all",     as: :all_sessions
      delete "sessions/:session_id", to: "users/sessions#destroy_session", as: :session

      resources :social_identities, path: "identities", controller: "users/social_identities", only: [:destroy]
      resources :webauthn_credentials, path: "webauthn", controller: "users/webauthn_credentials",
                only: %i[new create destroy] do
        # sudo mode: the MFA challenge re-posts to `new`
        post "new", to: "users/webauthn_credentials#new", on: :collection, as: nil
      end
      resource :totp_credential, path: "totp", controller: "users/totp_credentials", only: %i[new create destroy] do
        post :regenerate_backup, to: "users/totp_credentials#regenerate_backup"
        post "new", to: "users/totp_credentials#new", as: nil
      end
      resources :oauth_authorizations, path: "authorizations", controller: "users/oauth_authorizations",
only: %i[index destroy]
    end
  end
end
