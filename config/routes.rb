# frozen_string_literal: true

Rails.application.routes.draw do
  mount MissionControl::Jobs::Engine, at: "jobs", constraints: AdminConstraint.new

  root to: "welcome#index"

  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest, defaults: { format: :json }
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  resource :account, only: [:new, :create, :show, :update, :remove, :destroy]
  resource :session, only: [:new, :create, :destroy]
  resource :push_subscription, only: [:create, :destroy] do
    post :sync
  end

  namespace :target do
    resources :refreshes, only: [:create]
  end

  resources :groups, except: [:show] do
    resources :missing_checks, only: [:create], controller: "group_missing_checks"
  end
  resources :missing_checks, only: [:index, :create]

  resources :checks, only: [:index, :new, :show, :edit, :update, :destroy] do
    resources :counts, only: [:new, :create], controller: "check_counts"
    put :update_checklist_item, on: :member
  end

  resources :trello_integrations, only: [:new] do
    resources :check_types, only: [:index], controller: "trello_check_types"
    resources :checks, only: [:new, :create], controller: "trello_checks"
  end

  resources :github_integrations, only: [:new] do
    resources :check_types, only: [:index], controller: "github_check_types"
    resources :checks, only: [:new, :create], controller: "github_checks"
  end

  resources :manual_integrations, only: [:new] do
    resources :checks, only: [:new, :create], controller: "manual_checks"
  end

  get "/trello_integrations/create", to: "trello_integrations#create"
  get "/github_integrations/create", to: "github_integrations#create"

  if Rails.env.test? && ENV["FAKE_APIS"] != "false"
    require_relative "routes/fake_api"
  end
end
