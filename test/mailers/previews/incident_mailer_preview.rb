# Preview at http://localhost:3000/rails/mailers/incident_mailer/registered
class IncidentMailerPreview < ActionMailer::Preview
  def registered
    incident = Incident.order(:id).last
    guardian = incident.student.guardians.first || Guardian.new(name: "Responsável", email: "responsavel@example.com")
    IncidentMailer.with(incident:, guardian:).registered
  end
end
