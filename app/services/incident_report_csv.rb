require "csv"

# CSV that opens correctly in a pt-BR Excel: BOM, semicolons and decimal commas.
class IncidentReportCsv
  def initialize(report)
    @report = report
  end

  def render
    "﻿" + CSV.generate(col_sep: ";") do |csv|
      @csv = csv
      send(@report.view)
    end
  end

  private

  def students
    row "Matrícula", "Aluno", "Turma atual", "Infrações", "Elogios", "Pendentes", "Cancelados ou recusados", "Pontos no período", "Nota atual", *contact_header
    @report.by_student.each do |r|
      student = r.record
      row student.registration_number, student.full_name, r.detail, r.infractions, r.commendations, r.pending, r.canceled,
          r.points, student.display_score, *contacts(student)
    end
  end

  def incidents
    row "Data/hora", "Matrícula", "Aluno", "Turma", "Código", "Item", "Categoria", "Pontos", "Local", "Observação",
        "Registrado por", "Situação", "Motivo do cancelamento ou da recusa", *contact_header
    @report.detailed_incidents.each do |i|
      row i.occurred_at.strftime("%d/%m/%Y %H:%M"), i.student.registration_number, i.student.full_name, i.class_group.name,
          i.infraction.code, i.infraction.description, i.infraction.category_label, i.points, i.location, i.description,
          i.user.name, i.status_label, (i.cancel_reason || i.reject_reason), *contacts(i.student)
    end
  end

  def summary
    row "Seção", "Item", "Alunos", "Infrações", "Elogios", "Pendentes", "Cancelados ou recusados", "Pontos"
    t = @report.totals
    row "Total", "", t.students, t.infractions, t.commendations, t.pending, t.canceled, t.points
    @report.summary_sections.each do |section, rows|
      rows.each { |r| row section, r.label, r.students, r.infractions, r.commendations, r.pending, r.canceled, r.points }
    end
  end

  def contact_header = @report.contacts ? [ "Responsáveis" ] : []
  def contacts(student) = @report.contacts ? [ student.guardians.map(&:to_s).join(" | ") ] : []

  def row(*values) = @csv << values.map { |v| cell(v) }

  def cell(value)
    case value
    when BigDecimal, Float then format("%.2f", value).tr(".", ",")
    # Text typed by users must never run as a spreadsheet formula.
    when String then value.match?(/\A[=+\-@\t\r]/) ? "'#{value}" : value
    else value
    end
  end
end
