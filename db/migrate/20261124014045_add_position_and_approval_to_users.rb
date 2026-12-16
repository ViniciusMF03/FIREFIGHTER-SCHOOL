class AddPositionAndApprovalToUsers < ActiveRecord::Migration[8.1]
  def up
    # Cargo the person typed (Soldado, Professor...). It identifies them; it grants nothing.
    add_column :users, :position, :string
    # Self sign-ups wait for a commander; accounts that already exist are approved.
    add_column :users, :approved_at, :datetime
    execute "UPDATE users SET approved_at = created_at"
  end

  def down
    remove_column :users, :approved_at
    remove_column :users, :position
  end
end
