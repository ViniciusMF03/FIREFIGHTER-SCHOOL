# Filters and totals behind the reports screen, the PDF and the CSV.
# `scope` is the policy scope, so a monitor only ever reports on their own records.
class IncidentReport
  include ActiveModel::Model
  include ActiveModel::Attributes

  VIEWS = { "students" => "Por aluno", "incidents" => "Registros detalhados", "summary" => "Resumo geral" }.freeze
  PERIODS = { "month" => "Mês", "year" => "Ano inteiro", "custom" => "Entre datas", "all" => "Todo o histórico" }.freeze
  KINDS = { "infraction" => "Só infrações", "commendation" => "Só elogios" }.freeze
  STATUSES = { "active" => "Aprovados", "pending" => "Aguardando aprovação", "canceled" => "Cancelados", "rejected" => "Recusados", "any" => "Todas as situações" }.freeze
  MONTHS = %w[Janeiro Fevereiro Março Abril Maio Junho Julho Agosto Setembro Outubro Novembro Dezembro].freeze
  YEARS = (2000..2100)

  # pending: waiting for a commander. canceled: canceled or rejected. Neither adds points.
  Totals = Struct.new(:records, :students, :infractions, :commendations, :pending, :canceled, :points)
  Row = Struct.new(:label, :detail, :students, :infractions, :commendations, :pending, :canceled, :points, :record)

  attribute :view, :string, default: "students"
  attribute :period, :string, default: "month"
  attribute :month, :integer
  attribute :year, :integer
  attribute :from, :date
  attribute :to, :date
  attribute :class_group_id, :integer
  attribute :shift, :string
  attribute :kind, :string
  attribute :category, :string
  attribute :infraction_id, :integer
  attribute :user_id, :integer
  attribute :status, :string, default: "active"
  attribute :q, :string
  attribute :min_count, :integer
  attribute :contacts, :boolean, default: false

  validate :custom_period_is_valid

  def initialize(scope:, **attrs)
    @scope = scope
    super(**attrs)
    # Unknown values (hand-edited URLs) fall back to the defaults.
    self.view = "students" unless VIEWS.key?(view)
    self.period = "month" unless PERIODS.key?(period)
    self.status = "active" unless STATUSES.key?(status)
    self.kind = nil unless KINDS.key?(kind)
    self.category = nil unless Infraction.categories.key?(category)
    self.shift = nil unless ClassGroup.shifts.key?(shift)
    self.month = Date.current.month unless (1..12).cover?(month)
    self.year = Date.current.year unless YEARS.cover?(year)
  end

  def range
    case period
    when "month" then Time.zone.local(year, month).all_month
    when "year" then Time.zone.local(year).all_year
    when "custom" then from&.in_time_zone&.beginning_of_day..to&.in_time_zone&.end_of_day
    end
  end

  def period_label
    case period
    when "month" then "#{MONTHS[month - 1]} de #{year}"
    when "year" then "Ano de #{year}"
    when "all" then "Todo o histórico"
    else
      [ ("de #{from.strftime('%d/%m/%Y')}" if from), ("até #{to.strftime('%d/%m/%Y')}" if to) ].compact.join(" ").upcase_first
    end
  end

  def title
    subject = { "infraction" => "infrações", "commendation" => "elogios" }[kind] || "registros"
    case view
    when "students" then kind == "infraction" ? "Alunos com infrações" : kind == "commendation" ? "Alunos com elogios" : "Alunos com registros"
    when "incidents" then "Relação de #{subject}"
    else period == "year" ? "Relatório anual" : "Resumo geral"
    end
  end

  # Every filter in use, so a printed report says what it contains.
  def filter_labels
    [
      ([ "Turma", ClassGroup.find_by(id: class_group_id)&.to_s || "não encontrada" ] if class_group_id),
      ([ "Turno", ClassGroup::SHIFT_LABELS[shift] ] if shift),
      ([ "Tipo", KINDS[kind] ] if kind),
      ([ "Categoria", Infraction::CATEGORY_LABELS[category] ] if category),
      ([ "Item", Infraction.find_by(id: infraction_id)&.then { |i| "#{i.code} – #{i.description}" } || "não encontrado" ] if infraction_id),
      ([ "Registrado por", User.find_by(id: user_id)&.name || "não encontrado" ] if user_id),
      ([ "Situação", STATUSES[status] ] unless status == "active"),
      ([ "Aluno", q.strip ] if q.present?),
      ([ "Mínimo", "#{min_count} registros por aluno" ] if minimum?)
    ].compact
  end

  def incidents
    @incidents ||= begin
      scope = filtered
      if minimum?
        repeat = filtered.group(:student_id).having("COUNT(*) >= ?", min_count).select(:student_id)
        scope = scope.where(student_id: repeat)
      end
      scope
    end
  end

  def detailed_incidents
    incidents.includes({ student: (contacts ? :guardians : []) }, :infraction, :user, :class_group, :canceled_by).recent_first
  end

  def totals
    @totals ||= Totals.new(*incidents.pick(
      Arel.sql("COUNT(*)"), Arel.sql("COUNT(DISTINCT incidents.student_id)"), *counters
    ) || [ 0, 0, 0, 0, 0, 0, 0 ])
  end

  # One row per student, worst balance first (best first when listing commendations).
  def by_student
    @by_student ||= begin
      data = incidents.group(:student_id).pluck(:student_id, *counters).index_by(&:first)
      students = Student.with_score.where(id: data.keys).includes(:class_group, *(contacts ? [ :guardians ] : []))
      rows = students.map do |student|
        Row.new(student.full_name, student.class_group.name, 1, *data[student.id].drop(1), student)
      end
      rows.sort_by { |r| [ kind == "commendation" ? -r.points : r.points, r.label ] }
    end
  end

  def by_month
    zone = Incident.connection.quote(Time.zone.tzinfo.name)
    month_sql = "TO_CHAR(incidents.occurred_at AT TIME ZONE 'UTC' AT TIME ZONE #{zone}, 'YYYY-MM')"
    found = grouped(month_sql).index_by(&:label)
    keys = period == "year" ? (1..12).map { |m| format("%d-%02d", year, m) } : found.keys.sort
    keys.map do |key|
      row = found[key] || Row.new(key, nil, 0, 0, 0, 0, 0, BigDecimal("0"))
      y, m = key.split("-").map(&:to_i)
      row.tap { |r| r.label = "#{MONTHS[m - 1]} de #{y}" }
    end
  end

  def by_class_group
    grouped("class_groups.id").each { |r| r.label = class_group_names[r.label] }.sort_by(&:label)
  end

  def by_category
    # Rails already turns the joined enum column into its name.
    found = grouped("infractions.category").index_by(&:label)
    Infraction.categories.keys.filter_map do |name|
      found[name]&.tap { |r| r.label = Infraction::CATEGORY_LABELS[name] }
    end
  end

  def by_infraction
    items = Infraction.where(id: incidents.select(:infraction_id)).index_by(&:id)
    rows = grouped("infractions.id").each do |r|
      item = items.fetch(r.label)
      r.label = "#{item.code} – #{item.description}"
    end
    rows.sort_by { |r| [ -(r.infractions + r.commendations + r.pending + r.canceled), r.label ] }
  end

  def by_location
    grouped("COALESCE(NULLIF(TRIM(incidents.location), ''), 'Não informado')")
      .sort_by { |r| [ -(r.infractions + r.commendations + r.pending + r.canceled), r.label ] }
  end

  def summary_sections
    { "Por mês" => by_month, "Por turma" => by_class_group, "Por categoria" => by_category,
      "Por item do regimento" => by_infraction, "Por local" => by_location }
  end

  # Only the filters in use, to rebuild the same report in links.
  def to_params
    attributes.reject { |_, v| v.blank? }
  end

  def filename
    stamp = case period
    when "month" then format("%d-%02d", year, month)
    when "year" then year.to_s
    when "all" then "completo"
    else [ from, to ].compact.map(&:iso8601).join("_a_")
    end
    "relatorio-#{{ 'students' => 'alunos', 'incidents' => 'registros', 'summary' => 'geral' }[view]}-#{stamp}"
  end

  private

  def minimum? = min_count.to_i > 1

  def filtered
    return @scope.none if invalid?

    scope = @scope.joins(:student, :infraction, :class_group)
    scope = scope.where(occurred_at: range) if range
    scope = scope.where(status: status) unless status == "any"
    scope = scope.where(class_group_id: class_group_id) if class_group_id
    scope = scope.where(class_groups: { shift: shift }) if shift
    scope = scope.where(infractions: { category: category }) if category
    scope = scope.where(infraction_id: infraction_id) if infraction_id
    scope = scope.where(user_id: user_id) if user_id
    # By the copied points: what the record was worth when it was made.
    scope = scope.where("incidents.points < 0") if kind == "infraction"
    scope = scope.where("incidents.points > 0") if kind == "commendation"
    scope = scope.merge(Student.search(q)) if q.present?
    scope
  end

  # Only approved records add points. Pending, canceled and rejected ones are counted apart.
  def counters
    active, canceled, pending, rejected = Incident.statuses.values_at("active", "canceled", "pending", "rejected")
    [
      "COUNT(*) FILTER (WHERE incidents.status = #{active} AND incidents.points < 0)",
      "COUNT(*) FILTER (WHERE incidents.status = #{active} AND incidents.points > 0)",
      "COUNT(*) FILTER (WHERE incidents.status = #{pending})",
      "COUNT(*) FILTER (WHERE incidents.status IN (#{canceled}, #{rejected}))",
      "COALESCE(SUM(incidents.points) FILTER (WHERE incidents.status = #{active}), 0)"
    ].map { |sql| Arel.sql(sql) }
  end

  def grouped(sql)
    expression = Arel.sql(sql)
    incidents.group(expression)
             .pluck(expression, Arel.sql("COUNT(DISTINCT incidents.student_id)"), *counters)
             .map { |label, students, *counts| Row.new(label, nil, students, *counts) }
  end

  def class_group_names
    @class_group_names ||= ClassGroup.all.to_h { |g| [ g.id, g.to_s ] }
  end

  def custom_period_is_valid
    return unless period == "custom"
    if from.nil? && to.nil?
      errors.add(:base, "Informe a data inicial ou a final.")
    elsif [ from, to ].compact.any? { |d| !YEARS.cover?(d.year) }
      errors.add(:base, "Datas fora do intervalo permitido.")
    elsif from && to && from > to
      errors.add(:base, "A data inicial deve ser anterior à final.")
    end
  end
end
