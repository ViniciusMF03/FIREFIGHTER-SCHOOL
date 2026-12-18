class UserMailer < ApplicationMailer
  helper :application

  # Sent when a commander registers an employee (or sends the access again).
  def access(user, token, commander)
    @user = user
    @commander = commander
    @url = edit_user_password_url(reset_password_token: token)
    @valid_for = "#{Devise.reset_password_within.in_days.round} dias"
    @school = Rails.configuration.x.school_name
    mail to: user.email, subject: "Seu acesso ao Conduta"
  end
end
