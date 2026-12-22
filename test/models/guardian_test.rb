require "test_helper"

class GuardianTest < ActiveSupport::TestCase
  test "needs a name and at least one contact" do
    assert_not Guardian.new(student: students(:ana), name: "João").valid?
    assert_not Guardian.new(student: students(:ana), phone: "67999998888").valid?
    assert Guardian.new(student: students(:ana), name: "João", email: "joao@example.com").valid?
  end

  test "rejects a short phone and a bad email" do
    assert_not Guardian.new(student: students(:ana), name: "João", phone: "9999").valid?
    assert_not Guardian.new(student: students(:ana), name: "João", email: "joao").valid?
  end

  test "formats mobile and landline numbers" do
    assert_equal "(67) 99999-8888", Guardian.new(phone: "67 999998888").formatted_phone
    assert_equal "(67) 3333-4444", Guardian.new(phone: "6733334444").formatted_phone
  end

  test "only mobile numbers get a WhatsApp number, in the international form" do
    g = Guardian.new
    { "(67) 99999-8888" => "5567999998888", "+55 67 99999-8888" => "5567999998888",
      "(67) 3333-4444" => nil, "67 8888-7777" => nil, "" => nil }.each do |typed, expected|
      g.phone = typed
      expected ? assert_equal(expected, g.whatsapp_number, typed) : assert_nil(g.whatsapp_number, typed)
    end
  end
end
