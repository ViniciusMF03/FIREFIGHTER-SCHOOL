# The class is copied into each incident (like the points), so moving a student to
# next year's class doesn't change the reports of past years.
class AddClassGroupToIncidents < ActiveRecord::Migration[8.1]
  def up
    add_reference :incidents, :class_group, foreign_key: true
    execute <<~SQL.squish
      UPDATE incidents SET class_group_id = students.class_group_id
      FROM students WHERE students.id = incidents.student_id
    SQL
    change_column_null :incidents, :class_group_id, false
  end

  def down
    remove_reference :incidents, :class_group, foreign_key: true
  end
end
