class CreateIncidents < ActiveRecord::Migration[8.1]
  def change
    create_table :incidents do |t|
      t.references :student, null: false, foreign_key: true
      t.references :infraction, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.text :description
      t.datetime :occurred_at, null: false
      t.string :location
      t.decimal :points, precision: 5, scale: 2, null: false
      t.integer :status, null: false, default: 0
      t.text :cancel_reason
      t.references :canceled_by, null: true, foreign_key: { to_table: :users }
      t.datetime :canceled_at

      t.timestamps
    end
    add_index :incidents, [ :student_id, :status ]
    add_index :incidents, :occurred_at
  end
end
