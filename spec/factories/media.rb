FactoryBot.define do
  factory :media do
    album { create(:memory).album }
    file { Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/photo.jpg"), "image/jpeg") }
  end
end
