class CreateStickers < ActiveRecord::Migration[8.1]
  def change
    # A sticker of the app's catalog stuck at a fixed slot of an album or of one of its photos.
    # Two optional references rather than a polymorphic owner, since a sticker on a photo belongs
    # to the photo and to its album at the same time; the check keeps a sticker from belonging to
    # neither. catalog_key names an image versioned with the code (StickerCatalog), never a file,
    # and position is one of five slots, never a coordinate.
    create_table :stickers do |t|
      t.references :album, foreign_key: true
      t.references :media, foreign_key: true, index: false
      t.string :catalog_key, null: false
      t.string :position, null: false

      t.timestamps

      t.check_constraint "album_id IS NOT NULL OR media_id IS NOT NULL", name: "stickers_have_an_owner"
    end

    # One sticker per slot, since stacking is out of the product: per photo, and per album among
    # the album's own stickers (those on no photo). The first also serves the lookup of a photo's
    # stickers.
    add_index :stickers, %i[media_id position], unique: true, where: "media_id IS NOT NULL",
      name: "index_stickers_on_media_id_and_position"
    add_index :stickers, %i[album_id position], unique: true, where: "media_id IS NULL",
      name: "index_stickers_on_album_id_and_position_album_level"
  end
end
