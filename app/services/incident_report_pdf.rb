require "prawn"
require "prawn/table"

class IncidentReportPdf
  include ApplicationHelper

  Prawn::Fonts::AFM.hide_m17n_warning = true
  RED = "B91C1C"
  GRAY = "64748B"

  def initialize(report, user:)
    @report = report
    @user = user
  end

  def render
    landscape = @report.view == "incidents" || @report.contacts
    @pdf = Prawn::Document.new(page_size: "A4", page_layout: landscape ? :landscape : :portrait,
                               margin: [ 36, 36, 48, 36 ], info: { Title: text(@report.title), Creator: "Conduta" })
    header
    totals
    send(@report.view)
    footer
    @pdf.render
  end

  private

  BANNER = Rails.root.join("app/assets/images/banner-escola.jpg").to_s.freeze
  BANNER_HEIGHT = 80

  # School banner (name plus both crests) centered at the top, app name under it.
  def header
    @pdf.image BANNER, height: BANNER_HEIGHT, position: :center
    @pdf.move_down 4
    @pdf.fill_color RED
    @pdf.text "Conduta · Corpo de Bombeiros Militar de Mato Grosso do Sul", size: 8.5, align: :center
    @pdf.fill_color "000000"
    @pdf.move_down 6
    @pdf.stroke_color "CBD5E1"
    @pdf.stroke_horizontal_rule
    @pdf.move_down 10
    @pdf.text text(@report.title), size: 18, style: :bold
    @pdf.text text(@report.period_label), size: 11
    @pdf.fill_color GRAY
    @report.filter_labels.each { |name, value| @pdf.text text("#{name}: #{value}"), size: 9 }
    @pdf.text "Somente registros feitos por #{text(@user.name)}", size: 9 if @user.monitor?
    @pdf.text text("Gerado por #{@user.name} em #{Time.current.strftime('%d/%m/%Y às %H:%M')}"), size: 9
    @pdf.fill_color "000000"
    @pdf.move_down 12
  end

  def totals
    t = @report.totals
    table [ [ "Alunos", "Infrações", "Elogios", "Pendentes", "Cancel./recus.", "Pontos" ],
           [ t.students, t.infractions, t.commendations, t.pending, t.canceled, points_text(t.points) ] ], numeric: 0..5
    @pdf.move_down 14
  end

  def students
    rows = @report.by_student.each_with_index.map do |r, index|
      cells = [ index + 1, r.label, r.record.registration_number, r.detail, r.infractions, r.commendations,
               points_text(r.points), decimal_text(r.record.display_score) ]
      @report.contacts ? cells << r.record.guardians.map(&:to_s).join("\n") : cells
    end
    head = [ "Nº", "Aluno", "Matrícula", "Turma", "Infr.", "Elog.", "Pontos", "Nota atual" ]
    head << "Responsáveis" if @report.contacts
    widths = @report.contacts ? { 0 => 28, 2 => 70, 3 => 55, 4 => 36, 5 => 36, 6 => 46, 7 => 50, 8 => 250 }
                              : { 0 => 28, 2 => 75, 3 => 60, 4 => 38, 5 => 38, 6 => 50, 7 => 55 }
    list head, rows, numeric: 4..7, widths:
  end

  def incidents
    rows = @report.detailed_incidents.map do |i|
      notes = [ i.location, i.description, status_note(i) ].compact_blank.join("\n")
      notes = [ notes, *i.student.guardians.map(&:to_s) ].compact_blank.join("\n") if @report.contacts
      [ i.occurred_at.strftime("%d/%m/%Y %H:%M"), "#{i.student.full_name}\nMat. #{i.student.registration_number}",
       i.class_group.name, "#{i.infraction.code} – #{i.infraction.description}", notes, i.user.name, (i.counts? ? points_text(i.points) : "(#{points_text(i.points)})") ]
    end
    list [ "Data/hora", "Aluno", "Turma", "Item", "Local / observação", "Registrado por", "Pontos" ], rows,
         numeric: 6..6, widths: { 0 => 80, 1 => 140, 2 => 50, 3 => 150, 5 => 85, 6 => 48 }
  end

  def summary
    @report.summary_sections.each do |title, rows|
      next if rows.empty?
      @pdf.start_new_page if @pdf.cursor < 90
      @pdf.text title, size: 12, style: :bold
      @pdf.move_down 4
      list [ "", "Alunos", "Infr.", "Elog.", "Pend.", "Canc./rec.", "Pontos" ],
           rows.map { |r| [ r.label, r.students, r.infractions, r.commendations, r.pending, r.canceled, points_text(r.points) ] },
           numeric: 1..6, widths: { 1 => 46, 2 => 40, 3 => 40, 4 => 40, 5 => 58, 6 => 52 }
      @pdf.move_down 14
    end
  end

  # Records whose points don't count say so, with the reason.
  def status_note(incident)
    case incident.status
    when "canceled" then "CANCELADO: #{incident.cancel_reason}"
    when "rejected" then "RECUSADO: #{incident.reject_reason}"
    when "pending" then "AGUARDANDO APROVAÇÃO"
    end
  end

  def list(head, rows, **)
    return @pdf.text("Nenhum registro encontrado com estes filtros.", size: 11) if rows.empty?
    table([ head, *rows ], **)
  end

  def table(data, numeric:, widths: {})
    data = data.map { |cells| cells.map { |c| text(c) } }
    @pdf.table(data, header: true, width: @pdf.bounds.width, column_widths: widths,
                     cell_style: { size: 8.5, padding: [ 4, 5 ], borders: [ :bottom ], border_color: "CBD5E1" }) do |t|
      t.row(0).font_style = :bold
      t.row(0).background_color = "F1F5F9"
      t.columns(numeric).align = :right
    end
  end

  def footer
    @pdf.repeat(:all) do
      @pdf.fill_color GRAY
      @pdf.draw_text "Documento com dados de menores - uso restrito (LGPD)", at: [ 0, -24 ], size: 8
      @pdf.draw_text "Conduta © #{Date.current.year} Vinicius Macedo Ferrer", at: [ 0, -34 ], size: 7
      @pdf.fill_color "000000"
    end
    @pdf.number_pages "Página <page> de <total>", at: [ @pdf.bounds.right - 120, -18 ], width: 120, align: :right, size: 8
  end

  # The built-in PDF fonts cover Portuguese; any other character becomes "?".
  def text(value)
    value.to_s.encode("Windows-1252", invalid: :replace, undef: :replace, replace: "?").encode("UTF-8")
  end
end
