require "test_helper"

class IncidentTest < ActiveSupport::TestCase
  test "a new record needs a location and an observation" do
    incident = Incident.new(student: students(:bruno), infraction: infractions(:phone), user: users(:monitor),
                            location: " ", description: "")
    assert_not incident.valid?
    assert incident.errors.added?(:location, :blank)
    assert incident.errors.added?(:description, :blank)

    incident.assign_attributes(location: "Sala 12", description: "ok")
    assert_not incident.valid?, "an observation of a few letters says nothing"
    incident.description = "Celular durante a prova"
    assert incident.valid?
  end

  test "old records without location or observation can still be reviewed" do
    incident = incidents(:ana_uniform)
    incident.update_columns(location: nil, description: nil)
    assert incident.cancel!(by: users(:commander), reason: "Registro duplicado")
  end

  test "copies points from infraction and keeps them after catalog change" do
    incident = Incident.create!(student: students(:bruno), infraction: infractions(:phone), user: users(:monitor),
                                location: "Sala 12", description: "Celular na aula")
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

  test "a record is reviewed only once, even if a stale copy tries again" do
    incident = incidents(:ana_uniform)
    incident.update!(status: :pending)
    stale = Incident.find(incident.id)
    assert incident.approve!(by: users(:commander))
    assert_not stale.approve!(by: users(:commander)), "second approval must be refused"
    assert_not stale.reject!(by: users(:commander), reason: "tarde demais")
    assert incident.reload.active?
    assert_nil incident.reject_reason
  end

  test "an already canceled record is not canceled again" do
    stale = Incident.find(incidents(:ana_uniform).id)
    assert incidents(:ana_uniform).cancel!(by: users(:commander), reason: "Primeiro")
    assert_not stale.cancel!(by: users(:other_monitor), reason: "Segundo")
    assert_equal "Primeiro", incidents(:ana_uniform).reload.cancel_reason
  end
end
