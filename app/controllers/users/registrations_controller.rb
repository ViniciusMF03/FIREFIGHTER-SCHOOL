# Open sign-up: name, e-mail, password and cargo. The access level is never chosen here.
class Users::RegistrationsController < Devise::RegistrationsController
  before_action :redirect_signed_in, only: [ :new, :create ]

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
end
