# When the person first changed how the album presents its photos (Album#curated!): empty for an
# album still shown as uploaded. It is what keeps album_curated reaching PostHog once per album.
#
# Albums whose layout or adjustment was already changed before the column existed were curated
# then, so they are marked with their last update rather than reported as curated for the first
# time on their next change. A reorder leaves no trace on the album to tell it apart; such an album
# is reported on its next curation. Plain SQL, so the migration keeps working whatever the model
# becomes.
class AddCuratedAtToAlbums < ActiveRecord::Migration[8.1]
  def change
    add_column :albums, :curated_at, :datetime

    up_only do
      execute <<~SQL
        UPDATE albums SET curated_at = updated_at
        WHERE layout <> 'two_columns' OR brightness <> 0 OR contrast <> 0 OR saturation <> 0 OR filter <> 'original'
      SQL
    end
  end
end
