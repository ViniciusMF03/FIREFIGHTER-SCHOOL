require "csv"

# Imports students from a CSV (e.g. the state school system export).
# Accepted headers (case/accents-insensitive): matricula|registration_number, nome|full_name, turma|class_group.
# Missing class groups are created for the given year.
class StudentImport
  Result = Struct.new(:created, :updated, :errors, keyword_init: true)

  HEADER_ALIASES = {
    registration_number: %w[matricula registration_number ra numero_matricula],
    full_name: %w[nome full_name nome_completo aluno],
    class_group: %w[turma class_group classe]
  }.freeze

  def initialize(content, year: nil)
    @content = content.to_s.dup.force_encoding("UTF-8")
    @content = @content.encode("UTF-8", "ISO-8859-1") unless @content.valid_encoding?
    @content.delete_prefix!("﻿")
    @year = year || Date.current.year
  end

  def call
    result = Result.new(created: 0, updated: 0, errors: [])
    rows = CSV.parse(@content, headers: true, col_sep: detect_separator, header_converters: ->(h) { normalize(h) })
    mapping = map_headers(rows.headers)
    missing = HEADER_ALIASES.keys - mapping.keys
    if missing.any?
      result.errors << "Colunas não encontradas: #{missing.join(', ')}. Cabeçalhos lidos: #{rows.headers.compact.join(', ')}"
      return result
    end

    Student.transaction do
      rows.each.with_index(2) do |row, line|
        import_row(row, mapping, line, result)
      end
      raise ActiveRecord::Rollback if result.errors.any?
    end
    result.created = result.updated = 0 if result.errors.any?
    result
  rescue CSV::MalformedCSVError => e
    Result.new(created: 0, updated: 0, errors: [ "CSV inválido: #{e.message}" ])
  end

  private

  def import_row(row, mapping, line, result)
    reg = row[mapping[:registration_number]].to_s.strip
    name = row[mapping[:full_name]].to_s.strip.squeeze(" ")
    group_name = row[mapping[:class_group]].to_s.strip
    return if reg.blank? && name.blank?

    group = ClassGroup.where(year: @year).where("LOWER(name) = ?", group_name.downcase).first ||
            ClassGroup.create(name: group_name, year: @year, shift: :morning)
    unless group.persisted?
      result.errors << "Linha #{line}: turma inválida (#{group.errors.full_messages.to_sentence})"
      return
    end

    student = Student.find_or_initialize_by(registration_number: reg)
    new_record = student.new_record?
    student.assign_attributes(full_name: name, class_group: group, active: true)
    if student.save
      new_record ? result.created += 1 : result.updated += 1
    else
      result.errors << "Linha #{line}: #{student.errors.full_messages.to_sentence}"
    end
  end

  def detect_separator
    first = @content.lines.first.to_s
    first.count(";") > first.count(",") ? ";" : ","
  end

  def normalize(header)
    I18n.transliterate(header.to_s).strip.downcase.gsub(/[^a-z0-9]+/, "_").delete_suffix("_")
  end

  def map_headers(headers)
    HEADER_ALIASES.each_with_object({}) do |(key, aliases), map|
      found = headers.find { |h| aliases.include?(h) }
      map[key] = found if found
    end
  end
end
