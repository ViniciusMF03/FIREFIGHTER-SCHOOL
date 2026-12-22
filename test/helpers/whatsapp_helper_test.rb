require "test_helper"

class WhatsappHelperTest < ActionView::TestCase
  include ApplicationHelper
  test "the message has the item, points and score, but not the internal observation" do
    incident = incidents(:ana_uniform)
    incident.update_columns(description: "Texto interno da monitoria", location: "Pátio")
    text = whatsapp_message(guardians(:ana_mother), incident)

    assert_match "Prezado(a) Maria Souza", text
    assert_match "registro disciplinar para Ana", text
    assert_match "no local Pátio", text
    assert_match "-0,20 ponto", text
    assert_match "Nota de conduta atual: *#{decimal_text(students(:ana).score)}*", text
    assert_no_match "Texto interno", text
  end

  test "the link opens WhatsApp for that number with the text filled in" do
    url = whatsapp_url(guardians(:ana_mother), incidents(:ana_uniform))
    assert url.start_with?("https://wa.me/5567999998888?text=Prezado%28a%29%20Maria")
  end
end
