require "rails_helper"

# == Schema Information
#
# Table name: albums
#
#  id         :bigint           not null, primary key
#  brightness :integer          default(0), not null
#  contrast   :integer          default(0), not null
#  filter     :string           default("original"), not null
#  layout     :string           default("two_columns"), not null
#  saturation :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  memory_id  :bigint           not null
#
# Indexes
#
#  index_albums_on_memory_id  (memory_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (memory_id => memories.id)
#
RSpec.describe Album, type: :model do
  include ActiveJob::TestHelper

  let(:album) { create(:memory).album }

  it "belongs to exactly one memory" do
    expect { Album.create!(memory: album.memory) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "accepts only the known layouts" do
    album.layout = "carousel"

    expect(album).not_to be_valid
  end

  it "accepts only the known filters" do
    album.filter = "vintage"

    expect(album).not_to be_valid
  end

  it "keeps Active Record's own .none, with original as the neutral filter" do
    expect(Album.none).to be_a(ActiveRecord::Relation)
    expect(album).to be_filter_original
  end

  it "lists its photos in position order" do
    first, second = create(:media, album:), create(:media, album:)
    first.update_column(:position, 3)

    expect(album.reload.media).to eq([ second, first ])
  end

  it "has no cover while empty, and its first photo as cover afterwards" do
    expect(album.cover).to be_nil

    first = create(:media, album:)
    create(:media, album:)

    expect(album.reload.cover).to eq(first)
  end

  it "destroys its photos, and purges their files, with it" do
    blob = create(:media, album:).file.blob

    expect { perform_enqueued_jobs { album.destroy } }.to change(Media, :count).by(-1)

    expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
  end

  describe "#add_media" do
    it "turns the uploaded files into photos, in the order received" do
      blobs = [ uploaded_blob("photo.jpg", filename: "a.jpg"), uploaded_blob("photo.png", filename: "b.png", content_type: "image/png") ]

      result = album.add_media(blobs)

      expect(result.added.map { |photo| photo.file.filename.to_s }).to eq(%w[a.jpg b.png])
      expect(result.rejected).to be_empty
      expect(album.media.map(&:position)).to eq([ 1, 2 ])
      expect(album.media.map(&:cover)).to eq([ true, false ])
    end

    it "continues the positions of the photos already in the album" do
      create(:media, album:)

      album.add_media([ uploaded_blob ])

      expect(album.media.map(&:position)).to eq([ 1, 2 ])
      expect(album.media.count(&:cover)).to eq(1)
    end

    it "refuses a PNG over the resolution limit and purges it, keeping the rest" do
      huge = uploaded_blob("over_25_megapixels.png", content_type: "image/png")

      result = album.add_media([ uploaded_blob, huge ])

      expect(result.added.size).to eq(1)
      expect(result.rejected.first.reason).to eq("tem mais de 25 megapixels, o máximo para PNG. Salve em JPEG para enviar")
      expect(ActiveStorage::PurgeJob).to have_been_enqueued.with(huge)
    end

    it "keeps the valid files of an upload and purges the refused one" do
      refused = uploaded_blob("not_an_image.jpg", filename: "documento.pdf", content_type: "application/pdf")

      result = perform_enqueued_jobs { album.add_media([ uploaded_blob, refused, uploaded_blob ]) }

      expect(result.added.size).to eq(2)
      expect(result.rejected.map(&:filename)).to eq(%w[documento.pdf])
      expect(result.rejected.first.reason).to eq("não é uma imagem JPEG, PNG ou WebP")
      expect(album.media.map(&:position)).to eq([ 1, 2 ])
      expect(ActiveStorage::Blob.exists?(refused.id)).to be(false)
      expect(refused.service.exist?(refused.key)).to be(false)
    end

    it "refuses the whole upload, purging every file, when it has more than 10" do
      blobs = Array.new(11) { uploaded_blob }

      result = perform_enqueued_jobs { album.add_media(blobs) }

      expect(result.added).to be_empty
      expect(result.rejected.size).to eq(11)
      expect(result.rejected.first.reason).to eq("o limite é de 10 fotos por envio")
      expect(album.media).to be_empty
      expect(ActiveStorage::Blob.count).to eq(0)
    end

    it "accepts exactly 10 files" do
      result = album.add_media(Array.new(10) { uploaded_blob })

      expect(result.added.size).to eq(10)
    end

    it "tells when the upload put the first photo in the album, and only then" do
      expect(album.add_media([ uploaded_blob ]).first_photo).to be(true)
      expect(album.add_media([ uploaded_blob ]).first_photo).to be(false)
    end

    it "doesn't count a fully refused upload as the first photo" do
      refused = uploaded_blob("not_an_image.jpg", filename: "documento.pdf", content_type: "application/pdf")

      expect(album.add_media([ refused ]).first_photo).to be(false)
    end
  end

  describe "#choose_cover" do
    it "makes the photo the cover, taking it from the previous one" do
      first, second = create(:media, album:), create(:media, album:)

      album.choose_cover(second)

      expect(album.cover).to eq(second)
      expect(first.reload).not_to be_cover
      expect(album.media.where(cover: true)).to contain_exactly(second)
    end

    it "keeps things as they are when the photo already is the cover" do
      first = create(:media, album:)
      create(:media, album:)

      album.choose_cover(first)

      expect(album.media.where(cover: true)).to contain_exactly(first)
    end

    it "refuses a photo of another album, leaving the cover alone" do
      first = create(:media, album:)
      stranger = create(:media)

      expect { album.choose_cover(stranger) }.to raise_error(ArgumentError)
      expect(first.reload).to be_cover
      expect(stranger.reload).to be_cover
    end
  end
end
