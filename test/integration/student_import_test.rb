require "test_helper"

class StudentImportTest < ActiveSupport::TestCase
  test "imports with semicolons and accented headers, creates class groups, updates existing" do
    csv = "Matrícula;Nome;Turma\n1001;Ana Souza Atualizada;8º A\n2001;Novo Aluno;9º C\n"
    result = StudentImport.new(csv, year: 2026).call
    assert_empty result.errors
    assert_equal 1, result.created
    assert_equal 1, result.updated
    assert_equal "Ana Souza Atualizada", students(:ana).reload.full_name
    assert ClassGroup.exists?(name: "9º C", year: 2026)
  end

  test "rolls back everything on a bad row" do
    csv = "matricula,nome,turma\n3001,Fulano,8º A\n3002,,8º A\n"
    result = StudentImport.new(csv).call
    assert_not_empty result.errors
    assert_not Student.exists?(registration_number: "3001")
  end

  test "reports missing columns" do
    result = StudentImport.new("a,b\n1,2\n").call
    assert_match "Colunas não encontradas", result.errors.first
  end
end
