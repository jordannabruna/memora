# The stickers the app offers: a small set of images versioned with the code, under
# app/assets/images/stickers, each identified by a key. A Sticker stores the key, never a file, so
# sticking one on a photo uploads nothing and removing it leaves nothing behind in the bucket.
# Stickers sent by the person are out of the product for now; one would be a record with a file of
# its own, which nothing here rules out.
#
# A key, once shipped, is never renamed or removed: saved stickers point at it. Retiring an image
# means keeping its key and drawing it again.
class StickerCatalog
  # One sticker of the catalog. The label, in the app's language, is what a screen reader reads for
  # the image; it lives in the locale (sticker_catalog.<key>), like the palette's tone names.
  Entry = Data.define(:key) do
    # The sticker's name for people, e.g. "Coração".
    def label
      I18n.t(key, scope: :sticker_catalog)
    end

    # Where the image sits in the asset pipeline, for image_tag and asset_path.
    def asset_path
      "stickers/#{key}.svg"
    end
  end

  # The catalog's keys, in the order a picker offers them. Each one has an SVG of the same name
  # under app/assets/images/stickers and a label in config/locales/pt-BR.yml.
  KEYS = %w[heart star sun flower leaf sparkles cloud music_note camera paper_plane].freeze

  ENTRIES = KEYS.to_h { |key| [ key, Entry.new(key:) ] }.freeze
  private_constant :ENTRIES

  # Every sticker of the catalog, in order.
  def self.entries
    ENTRIES.values
  end

  # Every key of the catalog, in order — what Sticker#catalog_key may hold.
  def self.keys
    KEYS
  end

  # The sticker with this key; raises KeyError for a key the catalog doesn't have.
  def self.fetch(key)
    ENTRIES.fetch(key.to_s)
  end
end
