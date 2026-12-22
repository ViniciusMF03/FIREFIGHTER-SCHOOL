require "test_helper"

# A monitor's record waits for a commander; only then do the points count and the family hear about it.
class IncidentApprovalTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActionMailer::TestHelper

  setup { guardians(:ana_mother).update!(email: "maria@example.com") }

  def record_as_monitor
    sign_in users(:monitor)
    post incidents_path, params: { incident: { student_id: students(:ana).id, infraction_id: infractions(:phone).id,
                                               description: "Celular na aula", location: "Sala 12", occurred_at: Time.current } }
    sign_out :user
    Incident.last
  end

  test "monitor's record waits and only the commander is e-mailed" do
    sign_in users(:monitor)
    before = students(:ana).score
    assert_enqueued_emails 1 do
      post incidents_path, params: { incident: { student_id: students(:ana).id, infraction_id: infractions(:phone).id,
                                                 description: "Celular na aula", location: "Sala 12", occurred_at: Time.current } }
    end
    incident = Incident.last
    assert incident.pending?
    assert_equal before, students(:ana).score
    follow_redirect!
    assert_match "enviado para aprovação", response.body
    assert_match "Aguardando aprovação do comandante", response.body
    perform_enqueued_jobs
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "cmd@test.local" ], mail.to
    assert_match incident_url(incident, host: "example.com"), mail.text_part.body.to_s
  end

  test "commander sees the pending list and approves: points count and the guardian is told" do
    incident = record_as_monitor
    before = students(:ana).score
    sign_in users(:commander)
    get incidents_path
    assert_match "Aguardando aprovação", response.body
    assert_enqueued_emails 1 do
      patch approve_incident_path(incident)
    end
    assert incident.reload.active?
    assert_equal users(:commander), incident.reviewed_by
    assert_equal before + incident.points, students(:ana).score
  end

  test "commander rejects with a reason: points never count and nobody is e-mailed" do
    incident = record_as_monitor
    before = students(:ana).score
    sign_in users(:commander)
    patch reject_incident_path(incident), params: { incident: { reject_reason: "" } }
    assert incident.reload.pending?, "reason is required"
    assert_no_enqueued_emails do
      patch reject_incident_path(incident), params: { incident: { reject_reason: "Aluno estava dispensado" } }
    end
    assert incident.reload.rejected?
    assert_equal "Aluno estava dispensado", incident.reject_reason
    assert_equal before, students(:ana).score
  end

  test "monitors and viewers cannot approve, and an approved record cannot be approved again" do
    incident = record_as_monitor
    [ :monitor, :viewer ].each do |role|
      sign_in users(role)
      patch approve_incident_path(incident)
      assert incident.reload.pending?
      sign_out :user
    end
    sign_in users(:commander)
    patch approve_incident_path(incident)
    assert_no_enqueued_emails { patch approve_incident_path(incident) }
    assert incident.reload.active?
  end
end
