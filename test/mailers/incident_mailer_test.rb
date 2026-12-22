require "test_helper"

class IncidentMailerTest < ActionMailer::TestCase
  setup { guardians(:ana_mother).update!(email: "maria@example.com") }

  test "infraction notice is short and goes only to that guardian" do
    mail = IncidentMailer.with(incident: incidents(:ana_uniform), guardian: guardians(:ana_mother)).registered
    assert_equal [ "maria@example.com" ], mail.to
    assert_match "Registro disciplinar: Ana Souza", mail.subject
    text = mail.text_part.body.to_s
    assert_match "Prezado(a) Maria Souza", text
    assert_match "registro disciplinar para Ana Souza (8º A)", text
    assert_match "L01 – Uniforme em desalinho (leve, -0,20 ponto)", text
    assert_match "Nota de conduta atual: 9,80", text
    assert_match "Escola Estadual Cívico-Militar Professor Alberto Elpídio Ferreira Dias (Professor Tito)", text
    assert_match "Ana Souza", mail.html_part.body.to_s
  end

  test "commendation has its own wording" do
    incident = Incident.create!(student: students(:ana), infraction: infractions(:praise), user: users(:monitor), location: "Quadra",
                                description: "Ajudou um colega")
    mail = IncidentMailer.with(incident:, guardian: guardians(:ana_mother)).registered
    assert_match "Elogio registrado: Ana Souza", mail.subject
    assert_match "recebeu um elogio", mail.text_part.body.to_s
    assert_match "no local Quadra", mail.text_part.body.to_s
  end

  test "the monitor's free-text note is not sent to families" do
    incidents(:ana_uniform).update!(description: "Texto interno da monitoria")
    mail = IncidentMailer.with(incident: incidents(:ana_uniform), guardian: guardians(:ana_mother)).registered
    assert_no_match "Texto interno", mail.body.encoded
  end
end
