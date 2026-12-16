class CreateInfractions < ActiveRecord::Migration[8.1]
  def change
    create_table :infractions do |t|
      t.string :code, null: false
      t.string :description, null: false
      t.integer :category, null: false, default: 0
      t.decimal :points, precision: 5, scale: 2, null: false
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :infractions, :code, unique: true
  end
end
