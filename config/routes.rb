Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up: 200 if the app boots and the database is reachable, 503
  # otherwise. Consumed by Render to decide whether to route traffic to an instance.
  get "up" => "health#show", as: :rails_health_check

  # Component catalog. Development only for now — the target is also-in-production restricted to
  # internal users, but that needs auth (Epic 66) to exist first. See docs/kickoff.md §16.
  mount Lookbook::Engine, at: "/lookbook" if Rails.env.development?

  # Render dynamic PWA files from app/views/pwa/*
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # OmniAuth's middleware intercepts POST /auth/:provider itself (the request phase, triggered
  # by a button_to — omniauth-rails_csrf_protection rejects a GET/link_to here); this route only
  # handles the callback phase, once Google redirects back.
  get "auth/:provider/callback" => "sessions#create"
  get "auth/failure" => "sessions/failures#show"

  get "login" => "sessions#new", as: :login
  resource :session, only: :destroy

  # The signed-in person's own profile: there is only ever one, Current.user's, so a singular
  # resource with no id in the URL. Export and account deletion will live on it.
  resource :profile, only: %i[show update]
  # The first-use tutorial: shown on the first sign-in and again whenever asked for from the
  # profile. Finishing or skipping it is a resource of its own under the tutorial, not an action.
  resource :tutorial, only: :show do
    resource :completion, only: :create, module: :tutorials
  end
  # Deleting the account, with a regret window: the confirmation (new) and the request (create);
  # during the window, the pending screen (show), taking the request back (destroy), and erasing
  # right away — a resource of its own under the deletion, not a custom action.
  resource :account_deletion, only: %i[new create show destroy] do
    resource :erasure, only: :create, module: :account_deletions
  end

  # Asking for a package of everything kept (built in the background), its state (show, which the
  # screen asks for while the package is being prepared), and downloading it once ready — the
  # download a resource of its own under the export.
  resources :exports, only: %i[create show] do
    resource :download, only: :show, module: :exports
  end

  # The index is the timeline, also served at the root.
  resources :memories do
    # Photos are added to and removed from the memory's album. show answers one photo's tile, for
    # the album grid to ask again while the photo is being prepared.
    resources :media, only: %i[create show destroy] do
      # Making this photo the memory's cover: a resource of its own, not a custom action on media.
      resource :cover, only: :create
      # Moving this photo in the album's order (swapping it with another, or taking it to the start
      # or the end): its position is a resource of its own, updated from the album editor.
      resource :position, only: :update
    end

    # Marking the memory as a favorite (create) and unmarking it (destroy): a resource of its own
    # rather than a toggle action, and each request says what it wants, so a double tap or a stale
    # tab can't flip it back by accident.
    resource :favorite, only: %i[create destroy]

    # The album editor: the memory's one album, so a singular resource with no id of its own.
    resource :album, only: %i[edit update] do
      # Sticking a sticker on one of the album's photos or on the album itself, swapping it for
      # another of the catalog, and removing it — each saved at once, from the editor's sticker mode.
      resources :stickers, only: %i[create update destroy]
    end
  end

  # Categories are created from the memory form, together with the memory (Memory#new_category_name),
  # so the only action of their own is deleting one — also from the memory form.
  resources :categories, only: :destroy

  # The signed-in home is the timeline of the person's memories.
  root "memories#index"
end
