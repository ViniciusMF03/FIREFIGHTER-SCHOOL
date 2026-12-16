require "test_helper"

class ReportsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "every role opens every report model in html, pdf and csv" do
    %i[monitor viewer commander].each do |role|
      sign_in users(role)
      IncidentReport::VIEWS.each_key do |view|
        get report_path(view:, period: "all", status: "any")
        assert_response :success
        get report_path(view:, period: "all", format: :pdf)
        assert_equal "application/pdf", response.media_type
        get report_path(view:, period: "all", format: :csv)
        assert_equal "text/csv", response.media_type
      end
    end
  end

  test "monitor reports only on own records, even when asking for someone else's" do
    sign_in users(:monitor)
    get report_path(view: "incidents", period: "all", status: "any", format: :csv)
    assert_includes response.body, "L01"
    assert_not_includes response.body, "M01"
    get report_path(view: "incidents", period: "all", status: "any", user_id: users(:other_monitor).id, format: :csv)
    assert_not_includes response.body, "M01"
  end

  test "guardian contacts are hidden from monitors everywhere" do
    sign_in users(:monitor)
    get student_path(students(:ana))
    assert_no_match "Maria Souza", response.body
    %i[html csv].each do |format|
      get report_path(period: "all", contacts: "1", format:)
      assert_no_match "Maria Souza", response.body
    end

    sign_in users(:viewer)
    get student_path(students(:ana))
    assert_match "Maria Souza", response.body
    get report_path(period: "all", contacts: "1", format: :csv)
    assert_match "Maria Souza", response.body
  end

  test "commander adds, edits and removes guardians with the student" do
    sign_in users(:commander)
    get edit_student_path(students(:ana))
    assert_response :success
    patch student_path(students(:ana)), params: { student: { guardians_attributes: {
      "0" => { id: guardians(:ana_mother).id, _destroy: "1" },
      "1" => { name: "José Souza", relationship: "father", phone: "(67) 98888-7777", email: "", _destroy: "" },
      "2" => { name: "", relationship: "mother", phone: "", email: "", _destroy: "" }
    } } }
    assert_redirected_to student_path(students(:ana))
    assert_equal [ "José Souza" ], students(:ana).guardians.reload.map(&:name)
  end

  test "guardian without contact shows an error and saves nothing" do
    sign_in users(:commander)
    assert_no_difference -> { Guardian.count } do
      patch student_path(students(:ana)), params: { student: { guardians_attributes: { "0" => { name: "José", relationship: "father" } } } }
    end
    assert_response :unprocessable_content
    assert_match "telefone ou e-mail", response.body
  end

  test "monitor cannot change guardians" do
    sign_in users(:monitor)
    patch student_path(students(:ana)), params: { student: { guardians_attributes: { "0" => { id: guardians(:ana_mother).id, _destroy: "1" } } } }
    assert_equal 1, students(:ana).guardians.reload.size
  end

  test "bad filters never break the page" do
    sign_in users(:commander)
    get report_path(view: "x", period: "x", month: "99", year: "-5", class_group_id: "99999999999999999999", infraction_id: "abc", min_count: "-1", kind: "x", status: "x")
    assert_response :success
    get report_path(period: "custom", from: "lixo")
    assert_response :success
    assert_match "Informe a data", response.body
    get report_path(period: "custom", from: "2026-02-01", to: "2026-01-01", format: :pdf)
    assert_response :redirect
  end
end
