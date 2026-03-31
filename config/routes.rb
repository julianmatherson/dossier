require "sidekiq/web"

Rails.application.routes.draw do
  devise_for :users

  authenticated :user, ->(user) { user.admin? || user.owner? } do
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
    resources :customers, only: [ :index, :show, :new, :create ] do
      resource :evidence_packet, only: :show
    end
    resources :jobs, only: [ :index, :show, :new, :create ]
    resources :appointments, only: [ :index, :new, :create ]
    resources :invoices, only: :index
    resources :recovery_sequences, path: "recovery-queue", only: :index
    resources :case_records, path: "cases", only: :index
    resources :testimonials, only: :index

    namespace :settings do
      resources :policies, only: :index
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
