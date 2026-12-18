require "test_helper"

class SignUpTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  def sign_up(**attrs)
    post user_registration_path, params: { user: {
      name: "Carla Dias", position: "Soldado", email: "carla@test.local",
      password: "senha1234", password_confirmation: "senha1234"
    }.merge(attrs) }
  end

  test "employees can't sign themselves up: the login page says the commander registers them" do
    get new_user_session_path
    assert_select "a[href=?]", new_user_registration_path, count: 0
    assert_match "O comandante faz o seu cadastro", response.body

    get new_user_registration_path
    assert_redirected_to new_user_session_path
    assert_no_difference -> { User.count } do
      sign_up(role: "commander", approved_at: Time.current.to_s, active: "1")
    end
    assert_redirected_to new_user_session_path
    follow_redirect!
    assert_match "O cadastro de funcionários é feito pelo comandante", response.body
  end

  test "the very first account becomes the commander and signs in" do
    Incident.delete_all
    User.delete_all
    get new_user_session_path
    assert_match "Crie a conta do comandante", response.body
    get new_user_registration_path
    assert_match "Primeiro acesso", response.body
    sign_up
    assert_redirected_to root_path
    user = User.find_by!(email: "carla@test.local")
    assert user.commander?
    assert user.approved?
    follow_redirect!
    assert_response :success
  end

  test "first-account sign-up errors are shown" do
    Incident.delete_all
    User.delete_all
    assert_no_difference -> { User.count } do
      sign_up(position: "", password: "123", password_confirmation: "456")
    end
    assert_response :unprocessable_content
    assert_match "Cargo ou função", response.body
  end

  test "commander approves with a profile, then the person signs in" do
    sign_in users(:commander)
    get users_path
    assert_match "Aguardando aprovação", response.body
    assert_match "Novo Soldado", response.body
    patch approve_user_path(users(:pending)), params: { role: "viewer" }
    assert users(:pending).reload.approved?
    assert users(:pending).viewer?

    sign_out :user
    post user_session_path, params: { user: { email: "novo@test.local", password: "secret123" } }
    get root_path
    assert_response :success
  end

  test "commander rejects a sign-up" do
    sign_in users(:commander)
    assert_difference -> { User.count }, -1 do
      delete reject_user_path(users(:pending))
    end
  end

  test "only commanders approve, and approved accounts cannot be rejected" do
    sign_in users(:monitor)
    patch approve_user_path(users(:pending)), params: { role: "commander" }
    assert users(:pending).reload.pending?

    sign_in users(:commander)
    assert_no_difference -> { User.count } do
      delete reject_user_path(users(:monitor))
    end
  end

  test "signed-in users don't see the sign-up page" do
    sign_in users(:monitor)
    get new_user_registration_path
    assert_redirected_to root_path
  end

  test "a link to an account that no longer exists shows a notice instead of an error" do
    sign_in users(:commander)
    get edit_user_path(id: 999_999), headers: { "HTTP_REFERER" => users_url }
    assert_redirected_to users_url
    follow_redirect!
    assert_match "Esse item não existe mais", response.body
  end
end
