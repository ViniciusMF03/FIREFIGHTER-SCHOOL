require "test_helper"

class IncidentReportTest < ActiveSupport::TestCase
  setup do
    Incident.delete_all
    @ninth = ClassGroup.create!(name: "9º B", year: 2026, shift: :afternoon)
    @carla = Student.create!(full_name: "Carla Dias", registration_number: "1003", class_group: @ninth)
    # October: Ana 2 infractions + 1 canceled, Bruno 1 commendation, Carla 1 infraction. One each in Nov/2026 and Oct/2025.
    record :ana, :uniform, "2026-10-05 08:00", location: "Pátio"
    record :ana, :phone, "2026-10-31 23:30"
    record(:ana, :phone, "2026-10-10 10:00").cancel!(by: users(:commander), reason: "Engano")
    record :bruno, :praise, "2026-10-12 09:00"
    record @carla, :uniform, "2026-10-01 00:00", user: :other_monitor
    record :ana, :uniform, "2026-11-01 00:10"
    record :bruno, :phone, "2025-10-15 09:00"
  end

  test "students with infractions in a month" do
    r = report(view: "students", period: "month", month: 10, year: 2026, kind: "infraction")
    assert_equal [ "Ana Souza", "Carla Dias" ], r.by_student.map(&:label)
    ana = r.by_student.first
    assert_equal 2, ana.infractions
    assert_equal BigDecimal("-0.70"), ana.points
  end

  test "month limits follow the school time zone" do
    assert_equal 1, report(period: "month", month: 11, year: 2026).totals.records
    assert_equal 4, report(period: "month", month: 10, year: 2026).totals.records
    by_month = report(view: "summary", period: "year", year: 2026).by_month
    assert_equal [ 3, 1 ], by_month.values_at(9, 10).map(&:infractions)
  end

  test "annual summary lists twelve months and every section adds up to the total" do
    Incident.order(:id).first.update_columns(location: nil) # records from before the location was required
    r = report(view: "summary", period: "year", year: 2026)
    assert_equal 12, r.by_month.size
    assert_equal "Relatório anual", r.title
    assert_equal 5, r.totals.records
    assert_equal BigDecimal("-0.60"), r.totals.points
    r.summary_sections.each do |name, rows|
      assert_equal r.totals.points, rows.sum(&:points), name
      assert_equal r.totals.infractions, rows.sum(&:infractions), name
    end
    assert_equal %w[Leve Média Elogio], r.by_category.map(&:label)
    assert_includes r.by_location.map(&:label), "Não informado"
  end

  test "canceled records are counted apart and never change points" do
    r = report(period: "month", month: 10, year: 2026, status: "any")
    assert_equal 1, r.totals.canceled
    assert_equal BigDecimal("-0.40"), r.totals.points
    assert_equal 1, report(period: "all", status: "canceled").totals.records
  end

  test "repeat filter, class, shift, author, item and student filters" do
    october = { period: "month", month: 10, year: 2026 }
    assert_equal [ "Ana Souza" ], report(**october, min_count: 2).by_student.map(&:label)
    assert_equal [ "Carla Dias" ], report(**october, class_group_id: @ninth.id).by_student.map(&:label)
    assert_equal [ "Carla Dias" ], report(**october, shift: "afternoon").by_student.map(&:label)
    assert_equal [ "Carla Dias" ], report(**october, user_id: users(:other_monitor).id).by_student.map(&:label)
    assert_equal [ "Ana Souza" ], report(**october, infraction_id: infractions(:phone).id).by_student.map(&:label)
    assert_equal [ "Bruno Lima" ], report(**october, q: "bruno").by_student.map(&:label)
    assert_equal [ "Bruno Lima" ], report(**october, category: "commendation").by_student.map(&:label)
  end

  test "custom dates include both days" do
    assert_equal 2, report(period: "custom", from: "2026-10-31", to: "2026-11-01").totals.records
    assert_equal 1, report(period: "custom", to: "2025-12-31").totals.records
  end

  test "bad dates give an error and no records" do
    [ {}, { from: "2026-12-01", to: "2026-01-01" }, { from: "9999-01-01" } ].each do |dates|
      r = report(period: "custom", **dates)
      assert r.invalid?
      assert_equal 0, r.totals.records
      assert_empty r.by_student
    end
  end

  test "past reports keep the class the student was in" do
    students(:ana).update!(class_group: @ninth)
    r = report(view: "summary", period: "month", month: 10, year: 2026, q: "ana souza")
    assert_equal [ "8º A (2026)" ], r.by_class_group.map(&:label)
  end

  test "pdf renders in every view, even with characters outside the font" do
    students(:ana).update!(full_name: "Ana Souza 🚒 Łukasz")
    IncidentReport::VIEWS.each_key do |view|
      [ true, false ].each do |contacts|
        pdf = IncidentReportPdf.new(report(view:, period: "all", status: "any", contacts:), user: users(:commander)).render
        assert pdf.start_with?("%PDF")
      end
    end
    assert IncidentReportPdf.new(report(period: "year", year: 2001), user: users(:monitor)).render.start_with?("%PDF")
  end

  test "csv is excel friendly and neutralizes formulas" do
    students(:ana).update!(full_name: "=HYPERLINK(1)")
    csv = IncidentReportCsv.new(report(view: "students", period: "year", year: 2026, contacts: true)).render
    assert csv.start_with?("﻿Matrícula;Aluno")
    assert_includes csv, "'=HYPERLINK(1)"
    assert_includes csv, "-0,90"
    assert_includes csv, "Maria Souza (Mãe): (67) 99999-8888"
  end

  private

  def report(**attrs) = IncidentReport.new(scope: Incident.all, **attrs)

  def record(student, infraction, time, user: :monitor, **attrs)
    student = students(student) if student.is_a?(Symbol)
    Incident.create!(student:, infraction: infractions(infraction), user: users(user), occurred_at: Time.zone.parse(time),
                     location: "Pátio", description: "Registro de teste", **attrs)
  end

  test "pending and rejected records are counted apart, never add points, and say so in the CSV" do
    waiting = record(:bruno, :uniform, "2026-10-20 10:00")
    waiting.update!(status: :pending)
    refused = record(:bruno, :phone, "2026-10-21 10:00")
    refused.update!(status: :pending)
    refused.reject!(by: users(:commander), reason: "Dispensado")
    october = { period: "month", month: 10, year: 2026 }

    pending = report(**october, status: "pending")
    assert_equal [ 1, 1, 0, BigDecimal("0") ], pending.totals.to_a.values_at(0, 4, 2, 6)
    assert_equal 1, pending.by_student.sum(&:pending)

    all = report(**october, status: "any")
    assert_equal 1, all.totals.pending
    assert_equal 2, all.totals.canceled, "canceled + rejected"
    assert_equal report(**october).totals.points, all.totals.points
    assert_equal all.totals.points, all.by_month.sum(&:points)

    csv = IncidentReportCsv.new(report(**october, view: "incidents", status: "any")).render
    assert_match "Aguardando aprovação", csv
    assert_match "Recusado;Dispensado", csv
  end
end
