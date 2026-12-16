class CreateGuardians < ActiveRecord::Migration[8.1]
  def change
    create_table :guardians do |t|
      t.references :student, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :relationship, null: false, default: 0
      t.string :phone
      t.string :email

      t.timestamps
    end
  end
end
