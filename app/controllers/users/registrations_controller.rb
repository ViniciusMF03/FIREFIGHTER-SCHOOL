# Employees never sign themselves up: the commander registers them in Usuários.
# This page only exists to create the very first account (the commander) on a new install.
class Users::RegistrationsController < Devise::RegistrationsController
  before_action :redirect_signed_in, only: [ :new, :create ]
  before_action :only_first_account, only: [ :new, :create ]

  def new
    @first_account = !User.exists?
    super
  end

  def create
    self.resource = User.register(sign_up_params)
    if resource.persisted?
      if resource.active_for_authentication?
        set_flash_message! :notice, :signed_up
        sign_up(resource_name, resource)
        redirect_to root_path
      else
        set_flash_message! :notice, :signed_up_but_pending_approval
        redirect_to new_user_session_path
      end
    else
      clean_up_passwords resource
      @first_account = !User.exists?
      render :new, status: :unprocessable_content
    end
  end

  private

  def sign_up_params
    params.expect(user: [ :name, :position, :email, :password, :password_confirmation ])
  end

  def redirect_signed_in
    redirect_to root_path if user_signed_in?
  end

  def only_first_account
    return unless User.exists?

    redirect_to new_user_session_path, alert: "O cadastro de funcionários é feito pelo comandante. Peça a ele o seu acesso."
  end
end
