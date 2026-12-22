# Opens WhatsApp with the guardian notice already written; the school's phone sends it.
# Nothing goes out automatically, so no WhatsApp account or contract is needed.
module WhatsappHelper
  def whatsapp_url(guardian, incident)
    "https://wa.me/#{guardian.whatsapp_number}?text=#{ERB::Util.url_encode(whatsapp_message(guardian, incident))}"
  end

  # Same content as the guardian e-mail. The monitor's internal observation is left out.
  def whatsapp_message(guardian, incident)
    student = incident.student
    praise = incident.points.positive?
    when_where = "em #{incident.occurred_at.strftime('%d/%m/%Y às %H:%M')}"
    when_where += ", no local #{incident.location}" if incident.location.present?
    opening = if praise
      "Informamos que #{student.full_name} (#{incident.class_group.name}) recebeu um elogio #{when_where}:"
    else
      "Informamos que foi feito um registro disciplinar para #{student.full_name} (#{incident.class_group.name}) #{when_where}:"
    end
    item = incident.infraction
    unit = incident.points.abs >= 2 ? "pontos" : "ponto"

    <<~TEXT.strip
      Prezado(a) #{guardian.name},

      #{opening}

      *#{item.code} – #{item.description}* (#{item.category_label.downcase}, #{points_text(incident.points)} #{unit})
      Nota de conduta atual: *#{decimal_text(student.score)}*

      Em caso de dúvidas, procure a coordenação da escola.
      #{Rails.configuration.x.school_name}
    TEXT
  end
end
