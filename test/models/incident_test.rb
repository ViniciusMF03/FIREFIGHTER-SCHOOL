require "test_helper"

class IncidentTest < ActiveSupport::TestCase
  test "copies points from infraction and keeps them after catalog change" do
    incident = Incident.create!(student: students(:bruno), infraction: infractions(:phone), user: users(:monitor))
    assert_equal BigDecimal("-0.50"), incident.points
    infractions(:phone).update!(points: -1.0)
    assert_equal BigDecimal("-0.50"), incident.reload.points
    assert_equal BigDecimal("9.50"), students(:bruno).score
  end

  test "cancel keeps record with author and reason" do
    incident = incidents(:ana_uniform)
    incident.cancel!(by: users(:commander), reason: "Erro de aluno")
    assert incident.reload.canceled?
    assert_equal users(:commander), incident.canceled_by
    assert_not_nil incident.canceled_at
    assert_equal BigDecimal("10.0"), students(:ana).score
  end

  test "cancel requires reason" do
    assert_raises(ActiveRecord::RecordInvalid) { incidents(:ana_uniform).cancel!(by: users(:commander), reason: "") }
  end

  test "cannot record with inactive infraction" do
    infractions(:phone).update!(active: false)
    incident = Incident.new(student: students(:bruno), infraction: infractions(:phone), user: users(:monitor))
    assert_not incident.valid?
  end
end

class InfractionTest < ActiveSupport::TestCase
  test "sign must match category" do
    assert_not Infraction.new(code: "X1", description: "x", category: :light, points: 0.5).valid?
    assert_not Infraction.new(code: "X2", description: "x", category: :commendation, points: -0.5).valid?
    assert Infraction.new(code: "X3", description: "x", category: :serious, points: -1).valid?
  end
end
