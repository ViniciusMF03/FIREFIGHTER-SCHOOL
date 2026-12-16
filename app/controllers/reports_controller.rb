class ReportsController < ApplicationController
  PREVIEW_LIMIT = 200

  def show
    authorize :report
    filters = params.permit(*IncidentReport.attribute_names).to_h.symbolize_keys
    @report = IncidentReport.new(scope: policy_scope(Incident), **filters)
    @report.contacts = false unless policy(Guardian).index?

    respond_to do |format|
      format.html { load_filter_options }
      format.csv { export(IncidentReportCsv.new(@report).render, "csv", "text/csv; charset=utf-8") }
      format.pdf { export(IncidentReportPdf.new(@report, user: current_user).render, "pdf", "application/pdf") }
    end
  end

  private

  def export(data, extension, type)
    return redirect_to(report_path(@report.to_params), alert: @report.errors.full_messages.to_sentence) if @report.invalid?
    send_data data, filename: "#{@report.filename}.#{extension}", type:, disposition: "attachment"
  end

  def load_filter_options
    @class_groups = ClassGroup.ordered
    @infractions = Infraction.ordered
    @users = current_user.monitor? ? User.none : User.where(id: Incident.select(:user_id)).ordered
    first_year = policy_scope(Incident).minimum(:occurred_at)&.year || Date.current.year
    @years = ([ first_year, @report.year ].min..[ Date.current.year, @report.year ].max).to_a.reverse
  end
end
