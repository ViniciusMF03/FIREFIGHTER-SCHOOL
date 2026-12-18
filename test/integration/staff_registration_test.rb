require "test_helper"

class StaffRegistrationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActionMailer::TestHelper

  def register(**attrs)
    post users_path, params: { user: { name: "Sd. Moura", position: "Soldado", email: "moura@test.local",
                                       role: "monitor", active: "1" }.merge(attrs) }
  end

  def access_link(mail)
    mail.text_part.body.to_s[%r{http://example\.com/users/password/edit\?reset_password_token=\S+}]
  end

  test "the commander registers an employee and the login goes to the employee's e-mail" do
    sign_in users(:commander)
    get new_user_path
    assert_select "input[name='user[password]']", count: 0
    assert_match "recebe no e-mail informado o login", response.body

    assert_enqueued_emails 1 do
      register
    end
    assert_redirected_to users_path
    follow_redirect!
    assert_match "login e o link para criar a senha foram enviados para moura@test.local", response.body
    user = User.find_by!(email: "moura@test.local")
    assert user.approved?
    assert user.monitor?

    perform_enqueued_jobs
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "moura@test.local" ], mail.to
    assert_equal "Seu acesso ao Conduta", mail.subject
    assert_match "moura@test.local", mail.text_part.body.to_s
    assert_match users(:commander).name, mail.text_part.body.to_s
    link = access_link(mail)
    assert link

    # The employee follows the link, creates a password and is signed in.
    sign_out :user
    get link
    assert_response :success
    assert_match "Crie a sua senha", response.body
    token = link[/reset_password_token=(\S+)/, 1]
    put user_password_path, params: { user: { reset_password_token: token, password: "nova-senha-1", password_confirmation: "nova-senha-1" } }
    assert_redirected_to root_path
    follow_redirect!
    assert_match "Senha criada!", response.body

    # The link works only once.
    sign_out :user
    put user_password_path, params: { user: { reset_password_token: token, password: "outra-senha-2", password_confirmation: "outra-senha-2" } }
    assert_match "já foi usado", response.body
    post user_session_path, params: { user: { email: "moura@test.local", password: "nova-senha-1" } }
    assert_redirected_to root_path
  end

  test "a password chosen by the commander on sign-up is ignored" do
    sign_in users(:commander)
    register(password: "senha-do-cmt", password_confirmation: "senha-do-cmt")
    assert_not User.find_by!(email: "moura@test.local").valid_password?("senha-do-cmt")
  end

  test "an inactive registration gets no e-mail until the commander sends the access" do
    sign_in users(:commander)
    assert_no_enqueued_emails { register(active: "0") }
    user = User.find_by!(email: "moura@test.local")
    user.update!(active: true)
    assert_enqueued_emails 1 do
      post send_access_user_path(user)
    end
    assert_redirected_to edit_user_path(user)
  end

  test "resending the access replaces the old link" do
    sign_in users(:commander)
    register
    perform_enqueued_jobs
    old = access_link(ActionMailer::Base.deliveries.last)[/token=(\S+)/, 1]
    user = User.find_by!(email: "moura@test.local")
    post send_access_user_path(user)
    perform_enqueued_jobs
    sign_out :user
    put user_password_path, params: { user: { reset_password_token: old, password: "nova-senha-1", password_confirmation: "nova-senha-1" } }
    assert_match "já foi usado", response.body
  end

  test "an expired link asks for a new one" do
    sign_in users(:commander)
    register
    perform_enqueued_jobs
    token = access_link(ActionMailer::Base.deliveries.last)[/token=(\S+)/, 1]
    sign_out :user
    travel 4.days do
      put user_password_path, params: { user: { reset_password_token: token, password: "nova-senha-1", password_confirmation: "nova-senha-1" } }
      assert_match "venceu. Peça ao comandante", response.body
    end
  end

  test "only the commander registers employees or sends access" do
    %i[monitor viewer].each do |role|
      sign_in users(role)
      assert_no_difference -> { User.count } do
        register(email: "#{role}-tentou@test.local", role: "commander")
      end
      assert_no_enqueued_emails { post send_access_user_path(users(:other_monitor)) }
      get new_user_path
      assert_response :redirect
      sign_out :user
    end
  end
end
