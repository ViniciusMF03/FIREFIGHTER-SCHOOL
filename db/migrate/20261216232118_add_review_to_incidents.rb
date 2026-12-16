# Records made by monitors wait for a commander's approval before their points count.
class AddReviewToIncidents < ActiveRecord::Migration[8.1]
  def change
    add_reference :incidents, :reviewed_by, foreign_key: { to_table: :users }, null: true
    add_column :incidents, :reviewed_at, :datetime
    add_column :incidents, :reject_reason, :text
    add_index :incidents, :status
  end
end
