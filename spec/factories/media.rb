# == Schema Information
#
# Table name: media
#
#  id         :bigint           not null, primary key
#  cover      :boolean          default(FALSE), not null
#  position   :integer          not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  album_id   :bigint           not null
#
# Indexes
#
#  index_media_on_album_id_cover  (album_id) UNIQUE WHERE cover
#
# Foreign Keys
#
#  fk_rails_...  (album_id => albums.id)
#
FactoryBot.define do
  factory :media do
    album { create(:memory).album }
    file { Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/photo.jpg"), "image/jpeg") }
  end
end
