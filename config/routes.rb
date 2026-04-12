require "sidekiq/web"

Rails.application.routes.draw do
  devise_for :users, controllers: { registrations: "users/registrations", sessions: "users/sessions" }

  resource :user_mfa_challenge, path: "users/mfa", controller: "users/mfa_challenges", only: [ :new, :create ] do
    post :resend, on: :collection
  end

  authenticated :user, ->(user) { user.platform_admin? } do
    mount Sidekiq::Web => "/ops/sidekiq"
  end

  get "up" => "rails/health#show", as: :rails_health_check

  authenticated :user do
    root "dashboard#show", as: :authenticated_root
  end

  root "home#index"
  get "pricing", to: "home#pricing"
  get "platform/:slug", to: "home#feature", as: :platform_feature

  resource :dashboard, only: :show, controller: :dashboard

  scope "w/:workspace_slug", as: :workspace do
    resources :customers, only: [ :index, :show, :new, :create, :edit, :update, :destroy ] do
      resource :evidence_packet, only: :show
    end
    resources :jobs, only: [ :index, :show, :new, :create, :edit, :update, :destroy ]
    resources :appointments, only: [ :index, :show, :new, :create, :edit, :update, :destroy ]
    resources :invoices, only: [ :index, :show, :new, :create, :edit, :update, :destroy ]
    resources :tasks, only: [ :index, :update ]
    resources :recovery_sequences, path: "recovery-queue", only: [ :index, :show, :edit, :update, :destroy ]
    resources :case_records, path: "cases", only: [ :index, :show, :new, :create, :edit, :update, :destroy ] do
      resources :case_tasks, only: [ :create, :update, :destroy ]
    end
    resources :testimonials, only: [ :index, :show, :edit, :update, :destroy ]
    resources :testimonial_requests, path: "testimonial-requests", only: [ :show, :edit, :update, :destroy ]

    namespace :ai do
      resource :triage, only: :show, controller: :triage do
        post :digest, on: :collection
        post :run, on: :collection
      end
      resources :suggestions, only: [] do
        patch :approve, on: :member
        patch :dismiss, on: :member
      end
    end

    namespace :settings do
      resource :security, only: :show, controller: :security
      resources :security_sessions, path: "security/sessions", only: :destroy
      resources :action_links, only: :index do
        member do
          patch :revoke
          patch :resend
          patch :rotate
        end
      end
      resource :invoice_workflow, only: [ :edit, :update ]
      resource :ai, only: [ :edit, :update ], controller: :ai
      resources :policies, only: [ :index, :show, :new, :create, :edit, :update, :destroy ] do
        member do
          get :request_signature
          post :create_signature_request
        end
      end
      resources :integrations, only: :index
    end
  end

  resources :action_links, only: :show, param: :token do
    patch :complete, on: :member
  end

  resources :testimonial_submissions, only: [ :show ], param: :token do
    post :create, on: :member
  end
end
