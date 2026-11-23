# Marks an account whose deletion was asked for and that is waiting out the regret window
# (User::DELETION_WINDOW). Empty for every other account. Indexed because the recurring job looks
# up the accounts whose window is over.
class AddDeletionRequestedAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :deletion_requested_at, :datetime
    add_index :users, :deletion_requested_at
  end
end
