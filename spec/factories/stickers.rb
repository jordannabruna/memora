# == Schema Information
#
# Table name: stickers
#
#  id          :bigint           not null, primary key
#  catalog_key :string           not null
#  position    :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  album_id    :bigint
#  media_id    :bigint
#
# Indexes
#
#  index_stickers_on_album_id                           (album_id)
#  index_stickers_on_album_id_and_position_album_level  (album_id,position) UNIQUE WHERE (media_id IS NULL)
#  index_stickers_on_media_id_and_position              (media_id,position) UNIQUE WHERE (media_id IS NOT NULL)
#
# Foreign Keys
#
#  fk_rails_...  (album_id => albums.id)
#  fk_rails_...  (media_id => media.id)
#
FactoryBot.define do
  # A sticker on the album itself by default; given a photo, it is on that photo and its album.
  factory :sticker do
    media { nil }
    album { media&.album || create(:memory).album }
    catalog_key { "heart" }
    position { "top_left" }

    # On a photo rather than on the album itself.
    trait :on_photo do
      media
    end
  end
end
