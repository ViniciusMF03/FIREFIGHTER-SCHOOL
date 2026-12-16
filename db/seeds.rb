# Development seed data. Replace the infraction catalog with the real values from the Regimento Interno.

# In production the initial password must come from COMMANDER_PASSWORD.
commander = User.find_or_create_by!(email: "comandante@escola.local") do |u|
  u.name = "Comandante"; u.password = Rails.env.local? ? "trocar123" : ENV.fetch("COMMANDER_PASSWORD"); u.role = :commander; u.active = true
end

[
  [ "L01", "Uniforme em desalinho",   :light,        -0.20 ],
  [ "L02", "Atraso para a formatura", :light,        -0.20 ],
  [ "M01", "Uso de celular em sala",  :medium,       -0.50 ],
  [ "G01", "Desrespeito a professor", :serious,      -1.00 ],
  [ "E01", "Ato meritório / elogio",  :commendation, +0.50 ]
].each do |code, desc, cat, pts|
  Infraction.find_or_create_by!(code:) { |i| i.description = desc; i.category = cat; i.points = pts; i.active = true }
end

if Rails.env.development?
  User.find_or_create_by!(email: "monitor@escola.local") do |u|
    u.name = "Monitor Silva"; u.password = "trocar123"; u.role = :monitor
  end
  User.find_or_create_by!(email: "visualizador@escola.local") do |u|
    u.name = "Coordenação"; u.password = "trocar123"; u.role = :viewer
  end

  year = Date.current.year
  groups = [ [ "8º A", "8º ano", :morning ], [ "8º B", "8º ano", :afternoon ], [ "9º A", "9º ano", :morning ] ].map do |name, grade, shift|
    ClassGroup.find_or_create_by!(name:, year:) { |g| g.grade = grade; g.shift = shift }
  end

  names = [ "Ana Clara Souza", "Bruno Henrique Lima", "Carla Mendes", "Diego Alves Rocha",
           "Eduarda Ferreira", "Felipe Santos", "Gabriela Costa", "Heitor Oliveira", "Isabela Nunes" ]
  names.each_with_index do |name, idx|
    Student.find_or_create_by!(registration_number: format("2026%04d", idx + 1)) do |s|
      s.full_name = name; s.class_group = groups[idx % groups.size]
    end
  end

  if Incident.none?
    student = Student.find_by!(registration_number: "20260001")
    Incident.create!(student:, infraction: Infraction.find_by!(code: "L01"), user: commander,
                     description: "Camisa para fora na formatura", location: "Pátio", occurred_at: 2.days.ago)
    Incident.create!(student:, infraction: Infraction.find_by!(code: "E01"), user: commander,
                     description: "Ajudou colega no exercício de evacuação", location: "Quadra", occurred_at: 1.day.ago)
  end
end
