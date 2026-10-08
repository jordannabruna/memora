class CreateMedia < ActiveRecord::Migration[8.1]
  def change
    # A photo of an album. The file itself is an Active Storage attachment; this row holds where
    # the photo sits in the album and whether it is the cover.
    create_table :media do |t|
      t.references :album, null: false, foreign_key: true, index: false
      t.integer :position, null: false
      t.boolean :cover, null: false, default: false

      t.timestamps

      # Deferred: checked at commit, so two photos can trade positions inside one transaction
      # when reordering arrives.
      t.unique_constraint %i[album_id position], deferrable: :deferred
    end

    # At most one cover per album, guaranteed by the database rather than by remembering to check.
    add_index :media, :album_id, unique: true, where: "cover", name: "index_media_on_album_id_cover"
  end
end
