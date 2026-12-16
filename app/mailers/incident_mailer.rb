# Short notice to a guardian when a record is made for their student.
class IncidentMailer < ApplicationMailer
  helper ApplicationHelper

  def registered
    @incident = params[:incident]
    @guardian = params[:guardian]
    @student = @incident.student
    @school = Rails.configuration.x.school_name
    subject = @incident.points.positive? ? "Elogio registrado" : "Registro disciplinar"
    mail to: @guardian.email, subject: "#{subject}: #{@student.full_name} (#{@incident.occurred_at.strftime('%d/%m/%Y')})"
  end

  # Tells a commander that a monitor's record is waiting for approval.
  def pending_review
    @incident = params[:incident]
    @commander = params[:commander]
    @student = @incident.student
    @school = Rails.configuration.x.school_name
    mail to: @commander.email, subject: "Registro para aprovar: #{@student.full_name} (#{@incident.user.name})"
  end
end
