Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up: 200 if the app boots and the database is reachable, 503
  # otherwise. Consumed by Render to decide whether to route traffic to an instance.
  get "up" => "health#show", as: :rails_health_check

  # TEMPORARY — sc-30: manual Sentry verification, removed right after use.
  get "sentry-test" => "sentry_smoke_test#show"

  # Component catalog. Development only for now — the target is also-in-production restricted to
  # internal users, but that needs auth (Epic 66) to exist first. See docs/kickoff.md §16.
  mount Lookbook::Engine, at: "/lookbook" if Rails.env.development?

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "pages#home"
end
