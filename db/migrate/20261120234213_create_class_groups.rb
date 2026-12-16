class CreateClassGroups < ActiveRecord::Migration[8.1]
  def change
    create_table :class_groups do |t|
      t.string :name, null: false
      t.string :grade
      t.integer :shift, null: false, default: 0
      t.integer :year, null: false

      t.timestamps
    end
  end
end
