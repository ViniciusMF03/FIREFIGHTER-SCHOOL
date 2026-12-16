class CreateStudents < ActiveRecord::Migration[8.1]
  def change
    create_table :students do |t|
      t.string :full_name, null: false
      t.string :registration_number, null: false
      t.references :class_group, null: false, foreign_key: true
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :students, :registration_number, unique: true
  end
end
