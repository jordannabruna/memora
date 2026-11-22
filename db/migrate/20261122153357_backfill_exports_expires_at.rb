# Packages finished before expiry existed have no expires_at, so they would never expire and never
# leave the bucket. They get the same window as any package, counted from when they finished
# (updated_at: nothing touches a completed export after that). Plain SQL rather than the model, so
# the migration keeps working whatever the model becomes.
class BackfillExportsExpiresAt < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE exports SET expires_at = updated_at + INTERVAL '7 days'
      WHERE status = 'completed' AND expires_at IS NULL
    SQL
  end

  # Nothing to undo: the column stays, and a filled expires_at is what every package has from now on.
  def down
  end
end
