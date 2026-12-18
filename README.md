# Conduta – Disciplinary Points App

Web app (mobile-friendly PWA) for the **Escola Cívico-Militar** monitors team (Corpo de Bombeiros) to record student conduct according to the *Regimento Interno*: infractions lose points, commendations earn points, and every record is kept in a searchable history.

---

## 1. Stack

| Layer | Choice |
|---|---|
| Framework | Ruby on Rails 8 |
| Database | PostgreSQL |
| Front-end | Hotwire (Turbo + Stimulus) + Tailwind CSS |
| Auth | Devise |
| Authorization | Pundit (roles: monitor, commander, viewer) |
| Dev environment | GitHub Codespaces (Dev Container) |

---

## 2. Start the project in GitHub Codespaces

### 2.1 Create the repository
1. On GitHub, create a new **empty** repository called `conduta`. Tick **Add a README** so it has a first commit.
2. Click **Code → Codespaces → Create codespace on main**.

### 2.2 Generate the Rails app (inside the Codespace terminal)
The default Codespace image already has Ruby. Check, then install Rails:

```bash
ruby -v          # should be 3.2 or higher
gem install rails
rails -v         # should be 8.x
```

Generate the app **in the current folder**. The `--devcontainer` flag makes Rails create a `.devcontainer/` with PostgreSQL already set up:

```bash
rails new . --database=postgresql --css=tailwind --devcontainer --force
```

> `--force` overwrites the GitHub README. Paste this README back afterwards.

### 2.3 Rebuild the Codespace with the new Dev Container
1. Commit and push:
   ```bash
   git add .
   git commit -m "Rails app skeleton"
   git push
   ```
2. Open the Command Palette (`Ctrl+Shift+P` / `Cmd+Shift+P`) → **Codespaces: Rebuild Container**.
3. Once it reopens, PostgreSQL is running beside the app.

### 2.4 Create the database and run the server
```bash
bin/rails db:create
bin/dev
```
Codespaces shows a pop-up for **port 3000**. Click **Open in Browser**.
To test on your phone, go to the **Ports** tab → right-click port 3000 → **Port Visibility → Public** (use this only for testing).

---

### 2.5 Run locally on macOS (alternative to Codespaces)
```bash
brew install rbenv ruby-build openssl@3 libyaml postgresql@16
brew services start postgresql@16
rbenv install 3.4.13          # version pinned in .ruby-version
bundle install
bin/rails db:setup            # create + migrate + seed
bin/dev
```
Seed logins (password `trocar123` in development; in production the commander's initial password comes from `COMMANDER_PASSWORD` and the other two are not created): `comandante@escola.local`, `monitor@escola.local`, `visualizador@escola.local`.

---

## 3. Domain model

```
User ──< Incident >── Student >── ClassGroup
             │
             └──> Infraction (catalog from the Regimento)
```

| Model | Main fields |
|---|---|
| **User** | name, email, password (Devise), `role` (monitor / commander / viewer), active |
| **ClassGroup** | name (e.g. "8º B"), grade, shift (morning / afternoon), year |
| **Student** | full_name, registration_number, class_group_id, photo, active |
| **Guardian** | student_id, name, `relationship` (mother / father / legal guardian / grandparent / other), phone, email |
| **Infraction** | code, description, `category` (light / medium / serious / commendation), points (e.g. `-0.20`, `+0.50`), active |
| **Incident** | student_id, infraction_id, user_id, class_group_id (copied from the student when recorded), description, occurred_at, location, `points` (copied from the infraction when recorded), `status` (active / canceled), cancel_reason, canceled_by_id |

**Score rule:** `score = BASE_SCORE (10.0) + sum(points of active incidents)`
The points are **copied** into each incident, so later changes to the regimento don't alter past records.

### 3.1 Generators
```bash
bundle add devise pundit
bin/rails generate devise:install
bin/rails generate devise User name:string role:integer active:boolean

bin/rails g model ClassGroup name:string grade:string shift:integer year:integer
bin/rails g model Student full_name:string registration_number:string:uniq class_group:references active:boolean
bin/rails g model Infraction code:string description:string category:integer points:decimal{5,2} active:boolean
bin/rails g model Incident student:references infraction:references user:references \
  description:text occurred_at:datetime location:string points:decimal{5,2} \
  status:integer cancel_reason:text canceled_by:references

bin/rails db:migrate
```
> After generating `Incident`, edit its migration: `canceled_by` must point to `users` → `t.references :canceled_by, foreign_key: { to_table: :users }, null: true`.

### 3.2 Enums (in the models)
```ruby
# app/models/user.rb
enum :role, { monitor: 0, commander: 1, viewer: 2 }

# app/models/infraction.rb
enum :category, { light: 0, medium: 1, serious: 2, commendation: 3 }

# app/models/incident.rb
enum :status, { active: 0, canceled: 1 }
before_validation { self.points ||= infraction&.points }

# app/models/student.rb
BASE_SCORE = 10.0
has_many :incidents
def score
  BASE_SCORE + incidents.active.sum(:points)
end
```

### 3.3 Seeds example (`db/seeds.rb`)
```ruby
User.find_or_create_by!(email: "comandante@escola.local") do |u|
  u.name = "Comandante"; u.password = "trocar123"; u.role = :commander; u.active = true
end

[
  ["L01", "Uniforme em desalinho",      :light,        -0.20],
  ["L02", "Atraso para a formatura",    :light,        -0.20],
  ["M01", "Uso de celular em sala",     :medium,       -0.50],
  ["G01", "Desrespeito a professor",    :serious,      -1.00],
  ["E01", "Ato meritório / elogio",     :commendation, +0.50],
].each do |code, desc, cat, pts|
  Infraction.find_or_create_by!(code:) { |i| i.description = desc; i.category = cat; i.points = pts; i.active = true }
end
```
> Replace these with the **real values from the Regimento Interno**.

```bash
bin/rails db:seed
```

---

## 4. Permissions (Pundit)

| Action | Monitor | Commander | Viewer |
|---|:-:|:-:|:-:|
| Search students | ✅ | ✅ | ✅ |
| Record incident | ✅ | ✅ | ❌ |
| Approve / reject a monitor's record (points count only after approval) | ❌ | ✅ | ❌ |
| Cancel/edit incident (with reason) | ❌ | ✅ | ❌ |
| Manage infraction catalog | ❌ | ✅ | ❌ |
| Register employees (send their login by e-mail) / manage students | ❌ | ✅ | ❌ |
| Reports (PDF / CSV) & dashboards | own records | ✅ | ✅ |
| See guardians' contacts | ❌ | ✅ | ✅ |

**Monitor records wait for approval.** A monitor's record starts as *pending*: commanders get an e-mail and a counter on Registros. The points count, and guardians are e-mailed, only after a commander approves it. A rejected record keeps the reason. A commander's own record counts at once.

**Only the commander registers employees.** There is no public sign-up: in Usuários → *Cadastrar funcionário*, the commander enters name, cargo, e-mail and profile. The employee gets an e-mail with their login and a one-time link to create their own password (valid for 3 days; the commander can resend it). The sign-up page only exists to create the very first commander account on an empty install.

**Records are never deleted.** A canceled incident keeps the original plus who canceled it and why.

---

## 5. Roadmap

### MVP
- [x] Login (Devise) + roles (Pundit)
- [x] CRUD for classes, students and infractions (commander)
- [x] Mobile screen: search student → pick infraction → description → save
- [x] Student page: current score + full history
- [x] Import students from CSV (state school system export): columns `matricula;nome;turma`
- [x] Commander cancels incidents with a reason (kept in history; editing = cancel + record again)

### Phase 2
- [ ] Commander alerts (score below threshold, X incidents per week)
- [ ] Dashboard: incidents by class, type, location, time of day
- [ ] Batch incident (a whole class at once)
- [x] Guardians (parents) and contacts on the student
- [x] Reports with filters: by student, detailed, monthly/annual summary; PDF (Prawn) and CSV

### Phase 3
- [ ] Installable PWA + offline mode
- [ ] Parent notification (e-mail / WhatsApp)
- [ ] Production deploy (Render / Fly.io / Heroku)

---

## 6. Privacy (LGPD)

The app stores data about **minors**, so:
- Each monitor gets their own login; shared accounts are not allowed.
- Use HTTPS only in production. Keep the database private and back it up regularly.
- Only collect what the regimento requires (no unnecessary personal data).
- Keep the audit trail (who recorded or changed each incident and when).
- Agree with the school management on who may access the data and for how long it's kept.

---

## 7. Useful commands

```bash
bin/dev                    # run server + Tailwind watcher
bin/rails console          # Ruby console with the app loaded
bin/rails db:migrate       # apply migrations
bin/rails db:seed          # load seed data
bin/rails test             # run tests
bin/rails routes | grep incident
```

---

## 8. Author and rights

**Conduta** was created and is maintained by **Vinicius Macedo Ferrer** ([@ViniciusMF03](https://github.com/ViniciusMF03)), for the monitors team of the Escola Cívico-Militar Prof. Alberto Elpídio Ferreira Dias (Corpo de Bombeiros Militar de Mato Grosso do Sul).

© 2026 Vinicius Macedo Ferrer. All rights reserved. See [LICENSE](LICENSE).
