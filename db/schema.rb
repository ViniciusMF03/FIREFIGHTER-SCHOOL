# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_16_232118) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "class_groups", force: :cascade do |t|
    t.string "name", null: false
    t.string "grade"
    t.integer "shift", default: 0, null: false
    t.integer "year", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "guardians", force: :cascade do |t|
    t.bigint "student_id", null: false
    t.string "name", null: false
    t.integer "relationship", default: 0, null: false
    t.string "phone"
    t.string "email"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["student_id"], name: "index_guardians_on_student_id"
  end

  create_table "incidents", force: :cascade do |t|
    t.bigint "student_id", null: false
    t.bigint "infraction_id", null: false
    t.bigint "user_id", null: false
    t.text "description"
    t.datetime "occurred_at", null: false
    t.string "location"
    t.decimal "points", precision: 5, scale: 2, null: false
    t.integer "status", default: 0, null: false
    t.text "cancel_reason"
    t.bigint "canceled_by_id"
    t.datetime "canceled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "class_group_id", null: false
    t.bigint "reviewed_by_id"
    t.datetime "reviewed_at"
    t.text "reject_reason"
    t.index ["canceled_by_id"], name: "index_incidents_on_canceled_by_id"
    t.index ["class_group_id"], name: "index_incidents_on_class_group_id"
    t.index ["infraction_id"], name: "index_incidents_on_infraction_id"
    t.index ["occurred_at"], name: "index_incidents_on_occurred_at"
    t.index ["reviewed_by_id"], name: "index_incidents_on_reviewed_by_id"
    t.index ["status"], name: "index_incidents_on_status"
    t.index ["student_id", "status"], name: "index_incidents_on_student_id_and_status"
    t.index ["student_id"], name: "index_incidents_on_student_id"
    t.index ["user_id"], name: "index_incidents_on_user_id"
  end

  create_table "infractions", force: :cascade do |t|
    t.string "code", null: false
    t.string "description", null: false
    t.integer "category", default: 0, null: false
    t.decimal "points", precision: 5, scale: 2, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_infractions_on_code", unique: true
  end

  create_table "students", force: :cascade do |t|
    t.string "full_name", null: false
    t.string "registration_number", null: false
    t.bigint "class_group_id", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["class_group_id"], name: "index_students_on_class_group_id"
    t.index ["registration_number"], name: "index_students_on_registration_number", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "name", null: false
    t.integer "role", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "position"
    t.datetime "approved_at"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "guardians", "students"
  add_foreign_key "incidents", "class_groups"
  add_foreign_key "incidents", "infractions"
  add_foreign_key "incidents", "students"
  add_foreign_key "incidents", "users"
  add_foreign_key "incidents", "users", column: "canceled_by_id"
  add_foreign_key "incidents", "users", column: "reviewed_by_id"
  add_foreign_key "students", "class_groups"
end
