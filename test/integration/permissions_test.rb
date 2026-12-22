require "test_helper"

class PermissionsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "requires login" do
    get root_path
    assert_redirected_to new_user_session_path
  end

  test "inactive user cannot sign in" do
    post user_session_path, params: { user: { email: "old@test.local", password: "secret123" } }
    get root_path
    assert_redirected_to new_user_session_path
  end

  test "monitor records an incident" do
    sign_in users(:monitor)
    get new_incident_path(student_id: students(:bruno).id)
    assert_response :success
    assert_difference -> { Incident.count } do
      post incidents_path, params: { incident: { student_id: students(:bruno).id, infraction_id: infractions(:praise).id,
                                                 description: "Ajudou", location: "Pátio", occurred_at: Time.current } }
    end
    assert_redirected_to student_path(students(:bruno))
    assert_equal users(:monitor), Incident.last.user
    assert Incident.last.pending?
    assert_equal BigDecimal("10"), students(:bruno).score, "points wait for the commander"
  end

  test "a record without location or observation is not saved" do
    sign_in users(:monitor)
    assert_no_difference -> { Incident.count } do
      post incidents_path, params: { incident: { student_id: students(:bruno).id, infraction_id: infractions(:phone).id,
                                                 description: "", location: "", occurred_at: Time.current } }
    end
    assert_response :unprocessable_entity
    assert_select "#error_explanation, [role=alert]"
  end

  test "WhatsApp notice: only on approved records, only for who can see family contacts" do
    sign_in users(:commander)
    get incident_path(incidents(:ana_uniform))
    assert_select "a[href^='https://wa.me/5567999998888']", text: "Enviar no WhatsApp"

    get incident_path(incidents(:ana_phone_canceled))
    assert_select "a[href^='https://wa.me/']", count: 0

    sign_out :user
    sign_in users(:monitor)
    get incident_path(incidents(:ana_uniform))
    assert_select "a[href^='https://wa.me/']", count: 0
  end

  test "viewer cannot record" do
    sign_in users(:viewer)
    assert_no_difference -> { Incident.count } do
      post incidents_path, params: { incident: { student_id: students(:bruno).id, infraction_id: infractions(:praise).id } }
    end
  end

  test "monitor cannot cancel, commander can" do
    incident = incidents(:ana_uniform)
    sign_in users(:monitor)
    patch cancel_incident_path(incident), params: { incident: { cancel_reason: "x" } }
    assert incident.reload.active?

    sign_in users(:commander)
    patch cancel_incident_path(incident), params: { incident: { cancel_reason: "Registro duplicado" } }
    assert incident.reload.canceled?
  end

  test "monitor sees only own records in reports" do
    sign_in users(:monitor)
    get incidents_path
    assert_response :success
    assert_select "a[href=?]", incident_path(incidents(:ana_uniform))
    assert_select "a[href=?]", incident_path(incidents(:ana_phone_canceled)), count: 0
  end

  test "only commander manages catalog and users" do
    sign_in users(:monitor)
    get infractions_path
    assert_redirected_to root_path
    get users_path
    assert_redirected_to root_path

    sign_in users(:commander)
    get infractions_path
    assert_response :success
    get users_path
    assert_response :success
    get class_groups_path
    assert_response :success
  end

  test "all signed-in roles can search and view students" do
    %i[monitor viewer commander].each do |role|
      sign_in users(role)
      get root_path(q: "Ana")
      assert_response :success
      assert_match "Ana Souza", response.body
      get student_path(students(:ana))
      assert_response :success
    end
  end
end
