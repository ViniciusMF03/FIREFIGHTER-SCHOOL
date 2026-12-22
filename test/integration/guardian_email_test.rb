require "test_helper"

class GuardianEmailTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActionMailer::TestHelper

  def record_for(student)
    post incidents_path, params: { incident: { student_id: student.id, infraction_id: infractions(:phone).id,
                                               description: "Celular na aula", location: "Sala 12", occurred_at: Time.current } }
  end

  test "a commander's record goes out at once: one message per guardian with an e-mail" do
    guardians(:ana_mother).update!(email: "maria@example.com")
    students(:ana).guardians.create!(name: "José Souza", relationship: :father, email: "jose@example.com")
    students(:ana).guardians.create!(name: "Avó", relationship: :grandparent, phone: "67999990000")
    sign_in users(:commander)
    assert_enqueued_emails 2 do
      record_for(students(:ana))
    end
    follow_redirect!
    assert_match "2 responsáveis avisados por e-mail", response.body
    perform_enqueued_jobs
    assert_equal [ [ "jose@example.com" ], [ "maria@example.com" ] ], ActionMailer::Base.deliveries.map(&:to).sort
  end

  test "no e-mail on file: the record is saved and the commander is told" do
    sign_in users(:commander)
    assert_no_enqueued_emails do
      record_for(students(:bruno))
    end
    follow_redirect!
    assert_match "Nenhum responsável com e-mail cadastrado", response.body
  end

  test "a record that fails to save sends nothing" do
    guardians(:ana_mother).update!(email: "maria@example.com")
    infractions(:phone).update!(active: false)
    sign_in users(:commander)
    assert_no_enqueued_emails { record_for(students(:ana)) }
  end
end
