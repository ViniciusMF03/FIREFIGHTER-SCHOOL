class IncidentsController < ApplicationController
  def index
    authorize Incident
    scope = policy_scope(Incident).includes(:student, :infraction, :user).recent_first
    scope = scope.where(status: params[:status]) if Incident.statuses.key?(params[:status])
    scope = scope.where(class_group_id: params[:class_group_id]) if params[:class_group_id].present?
    scope = scope.where(occurred_at: Date.parse(params[:from]).beginning_of_day..) if valid_date?(params[:from])
    scope = scope.where(occurred_at: ..Date.parse(params[:to]).end_of_day) if valid_date?(params[:to])
    @class_groups = ClassGroup.ordered
    @incidents = scope.limit(200)
    @pending = policy_scope(Incident).pending.includes(:student, :infraction, :user, :class_group).recent_first if current_user.commander?
  end

  def show
    @incident = authorize Incident.find(params[:id])
  end

  def new
    @student = Student.find_by(id: params[:student_id])
    @incident = authorize Incident.new(student: @student, occurred_at: Time.current.change(sec: 0))
    redirect_to root_path, notice: "Busque o aluno primeiro." and return unless @student
    load_infractions
  end

  def create
    # A commander's record counts at once; a monitor's waits for a commander's approval.
    status = current_user.commander? ? :active : :pending
    @incident = Incident.new(incident_params.merge(user: current_user, status:))
    authorize @incident
    @student = @incident.student
    if @incident.save
      if @incident.pending?
        notify_commanders(@incident)
        redirect_to student_path(@incident.student),
                    notice: "Registro enviado para aprovação do comandante. Os pontos só contam depois da aprovação."
      else
        notified = notify_guardians(@incident)
        redirect_to student_path(@incident.student),
                    notice: "Registro salvo (#{helpers.points_text(@incident.points)}). #{notice_for(notified)}"
      end
    else
      load_infractions
      render :new, status: :unprocessable_content
    end
  end

  def cancel
    @incident = authorize Incident.find(params[:id])
    reason = params.dig(:incident, :cancel_reason).to_s.strip
    if reason.blank?
      redirect_to @incident, alert: "Informe o motivo do cancelamento."
    else
      return redirect_to(@incident, alert: "Esse registro já foi alterado.") unless @incident.cancel!(by: current_user, reason:)

      redirect_to student_path(@incident.student), notice: "Registro cancelado."
    end
  end

  def approve
    @incident = authorize Incident.find(params[:id])
    return redirect_back_or_to(incidents_path, alert: "Esse registro já foi revisado.") unless @incident.approve!(by: current_user)

    notified = notify_guardians(@incident)
    redirect_back_or_to incidents_path,
                        notice: "Registro de #{@incident.student.full_name} aprovado (#{helpers.points_text(@incident.points)}). #{notice_for(notified)}"
  end

  def reject
    @incident = authorize Incident.find(params[:id])
    reason = params.dig(:incident, :reject_reason).to_s.strip
    if reason.blank?
      redirect_to @incident, alert: "Informe o motivo da recusa."
    else
      return redirect_to(@incident, alert: "Esse registro já foi revisado.") unless @incident.reject!(by: current_user, reason:)

      redirect_to incidents_path, notice: "Registro de #{@incident.student.full_name} recusado. Os pontos não contam."
    end
  end

  private

  def notify_commanders(incident)
    User.commander.approved.where(active: true).where.not(email: [ nil, "" ]).find_each do |commander|
      IncidentMailer.with(incident:, commander:).pending_review.deliver_later
    end
  end

  def incident_params
    params.expect(incident: [ :student_id, :infraction_id, :description, :location, :occurred_at ])
  end

  # One e-mail per guardian, so families never see each other's addresses.
  def notify_guardians(incident)
    guardians = incident.student.guardians.where.not(email: [ nil, "" ])
    guardians.each { |guardian| IncidentMailer.with(incident:, guardian:).registered.deliver_later }
    guardians.size
  end

  def notice_for(count)
    case count
    when 0 then "Nenhum responsável com e-mail cadastrado."
    when 1 then "Responsável avisado por e-mail."
    else "#{count} responsáveis avisados por e-mail."
    end
  end

  def load_infractions
    @infractions = Infraction.active.ordered.group_by(&:category)
  end

  def valid_date?(str)
    str.present? && Date.parse(str)
  rescue Date::Error
    false
  end
end
