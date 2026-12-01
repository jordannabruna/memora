# When the person finished or skipped the first-use tutorial (sc-377). An account without it is
# sent to the tutorial on sign-in — accounts that existed before the tutorial too, on their next
# sign-in, so everyone sees it once.
class AddTutorialSeenAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :tutorial_seen_at, :datetime
  end
end
