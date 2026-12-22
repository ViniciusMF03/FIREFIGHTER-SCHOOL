module ApplicationHelper
  INPUT_CLASSES = "block w-full rounded-md border border-slate-300 bg-white px-3 py-2.5 text-base text-ink " \
                  "focus:border-brass focus:outline-none focus:ring-2 focus:ring-brass/30".freeze
  LABEL_CLASSES = "block text-sm font-medium text-slate-700 mb-1".freeze

  def input_classes = INPUT_CLASSES
  def label_classes = LABEL_CLASSES

  def btn_classes(kind = :primary)
    base = "inline-flex items-center justify-center gap-2 rounded-md px-4 py-2.5 text-sm font-semibold " \
           "transition-colors disabled:opacity-50 cursor-pointer"
    variant = {
      primary: "bg-red-700 text-white hover:bg-red-800 active:bg-red-900",
      secondary: "bg-white text-ink ring-1 ring-inset ring-slate-300 hover:bg-slate-50",
      danger: "bg-white text-red-700 ring-1 ring-inset ring-red-300 hover:bg-red-50"
    }.fetch(kind)
    "#{base} #{variant}"
  end

  def decimal_text(number) = format("%.2f", number).tr(".", ",")
  def points_text(points) = points.zero? ? "0,00" : format("%+.2f", points).tr(".", ",")

  def points_badge(points, muted: false)
    color = if muted then "bg-slate-100 text-slate-500 line-through"
    elsif points.negative? then "bg-red-50 text-red-700 ring-red-600/20"
    else "bg-emerald-50 text-emerald-700 ring-emerald-600/20"
    end
    tag.span(points_text(points), class: "numeral inline-flex rounded px-2 py-0.5 text-sm font-semibold ring-1 ring-inset #{color}")
  end

  # Score bands used across the app: below 7, 7 to 9, 9 and above.
  def score_band(score)
    if score < 7 then :low
    elsif score < 9 then :mid
    else :high
    end
  end

  def score_classes(score)
    { low: "bg-red-700 text-white", mid: "bg-amber-400 text-ink", high: "bg-emerald-700 text-white" }[score_band(score)]
  end

  def score_text_classes(score)
    { low: "text-red-700", mid: "text-amber-600", high: "text-emerald-700" }[score_band(score)]
  end

  def score_badge(score, size: :sm)
    sizes = { sm: "text-lg leading-none px-2 py-1 min-w-14", lg: "text-3xl px-4 py-2 min-w-24" }
    tag.span(decimal_text(score), class: "numeral inline-flex justify-center rounded font-semibold #{sizes[size]} #{score_classes(score)}")
  end

  def category_badge(infraction)
    color = { "light" => "bg-yellow-50 text-yellow-800", "medium" => "bg-orange-50 text-orange-800",
              "serious" => "bg-red-50 text-red-800", "commendation" => "bg-emerald-50 text-emerald-800" }[infraction.category]
    tag.span(infraction.category_label, class: "inline-flex rounded-md px-2 py-0.5 text-xs font-medium #{color}")
  end

  def status_badge(active)
    active ? tag.span("Ativo", class: "rounded-md bg-emerald-50 px-2 py-0.5 text-xs font-medium text-emerald-700")
           : tag.span("Inativo", class: "rounded-md bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-500")
  end

  # Number of sign-ups waiting for the commander, shown next to "Usuários".
  def pending_badge(count = User.pending.count)
    tag.span(count, class: "ml-1 rounded-full bg-amber-400 px-1.5 text-xs font-bold text-amber-950") if count.positive?
  end

  # Records waiting for the commander, shown next to "Registros" in the menu.
  def pending_incidents_badge = pending_badge(pending_incidents_count)

  def pending_incidents_count
    @pending_incidents_count ||= current_user&.commander? ? Incident.pending.count : 0
  end

  def incident_status_pill(incident)
    return if incident.active?
    color = incident.pending? ? "bg-amber-100 text-amber-900" : "bg-slate-100 text-slate-600"
    tag.span(incident.status_label, class: "inline-flex rounded-md px-2 py-0.5 text-xs font-medium #{color}")
  end

  def nav_link(label, path = nil, active_when: nil, &block)
    path, label = label, capture(&block) if block
    active = active_when ? controller_name.in?(Array(active_when)) : current_page?(path)
    state = active ? "text-white shadow-[inset_0_-3px_0_var(--color-brass)]" : "text-red-100 hover:text-white"
    link_to label, path, class: "inline-flex items-center px-3 py-3 md:py-5 text-[15px] font-medium transition-colors #{state}",
                         "aria-current": (active ? "page" : nil)
  end

  def l_datetime(time) = time ? l(time, format: "%d/%m/%Y %H:%M") : "—"

  def form_errors(record)
    return if record.errors.none?
    tag.div(class: "mb-4 rounded-lg border border-red-200 bg-red-50 p-3 text-sm text-red-800", role: "alert") do
      tag.p("Corrija os erros abaixo:", class: "font-semibold") +
        tag.ul(safe_join(record.errors.full_messages.map { |m| tag.li(m) }), class: "mt-1 list-disc pl-5")
    end
  end
end
