class UsersController < ApplicationController
  before_action :set_user, only: [ :edit, :update, :approve, :reject, :send_access ]

  def index
    authorize User
    @pending = policy_scope(User).pending.order(:created_at)
    @users = policy_scope(User).approved.ordered
  end

  # Gives a self sign-up access, with the profile the commander picked.
  def approve
    role = User.roles.key?(params[:role]) ? params[:role] : "monitor"
    @user.approve!(role:)
    redirect_to users_path, notice: "#{@user.name} aprovado como #{@user.role_label}."
  end

  # A sign-up that was never approved has no records, so it can be removed.
  def reject
    @user.destroy!
    redirect_to users_path, notice: "Cadastro de #{@user.name} recusado."
  end

  def new
    @user = authorize User.new(role: :monitor, active: true)
  end

  # The commander registers the employee; the login goes to the employee's e-mail.
  def create
    @user = authorize User.register_by_commander(user_params.except(:password, :password_confirmation))
    if @user.save
      @user.send_access_email(by: current_user) if @user.active?
      redirect_to users_path, notice: @user.active? ? "#{@user.name} cadastrado. O login e o link para criar a senha foram enviados para #{@user.email}." :
                                                      "#{@user.name} cadastrado como inativo. Ative a conta para enviar o acesso."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit; end

  def update
    attrs = user_params
    attrs = attrs.except(:password, :password_confirmation) if attrs[:password].blank?
    if @user == current_user && (attrs[:active] == "0" || (attrs[:role].present? && attrs[:role] != "commander"))
      redirect_to edit_user_path(@user), alert: "Você não pode desativar ou rebaixar a própria conta." and return
    end
    if @user.update(attrs)
      bypass_sign_in(@user) if @user == current_user
      redirect_to users_path, notice: "Usuário atualizado."
    else
      render :edit, status: :unprocessable_content
    end
  end

  # Sends the login e-mail again, e.g. when the link expired or the person lost it.
  def send_access
    @user.send_access_email(by: current_user)
    redirect_to edit_user_path(@user), notice: "Enviamos um novo e-mail de acesso para #{@user.email}."
  end

  private

  def set_user
    @user = authorize User.find(params[:id])
  end

  def user_params
    params.expect(user: [ :name, :position, :email, :role, :active, :password, :password_confirmation ])
  end
end
