Rails.application.routes.draw do
  # Sign-up only creates the first account (the commander); everyone else is registered in Usuários.
  devise_for :users, skip: [ :registrations ]
  devise_scope :user do
    get "cadastro", to: "users/registrations#new", as: :new_user_registration
    post "cadastro", to: "users/registrations#create", as: :user_registration
  end

  root "students#index"

  resources :students, except: [ :destroy ] do
    collection do
      get :import, action: :import_form
      post :import
    end
  end

  resources :incidents, only: [ :index, :new, :create, :show ] do
    member do
      patch :cancel
      patch :approve
      patch :reject
    end
  end

  resource :report, only: [ :show ]

  resources :class_groups, except: [ :show ]
  resources :infractions, except: [ :show, :destroy ]
  resources :users, except: [ :show, :destroy ] do
    member do
      patch :approve
      delete :reject
      post :send_access
    end
  end

  # Development only: inbox with the e-mails the app "sent".
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?

  get "up" => "rails/health#show", as: :rails_health_check
end
