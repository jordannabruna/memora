require "rails_helper"

RSpec.describe "Album curation", type: :request do
  let(:user) { User.find_by!(google_uid: "108234567890123456789") }
  let(:memory) { create(:memory, user:) }

  before do
    sign_in_via_google
    allow(Analytics).to receive(:capture)
  end

  let!(:photos) { Array.new(2) { create(:media, album: memory.album) } }

  def curations
    have_received(:capture).with(user, "album_curated", anything)
  end

  it "reports album_curated for the first layout chosen" do
    patch memory_album_path(memory), params: { album: { layout: "highlight_mosaic" } }, as: :turbo_stream

    expect(Analytics).to have_received(:capture).with(user, "album_curated", tool: "layout")
  end

  it "reports album_curated for the first adjustment applied" do
    patch memory_album_path(memory), params: { album: { brightness: 20, contrast: 0, saturation: 0 } }

    expect(Analytics).to have_received(:capture).with(user, "album_curated", tool: "adjustment")
  end

  it "reports album_curated for the first photo moved" do
    patch memory_media_position_path(memory, photos[1]), params: { to: "start" }

    expect(Analytics).to have_received(:capture).with(user, "album_curated", tool: "order")
  end

  it "reports album_curated for the first sticker" do
    post memory_album_stickers_path(memory), params: { sticker: { position: "center", catalog_key: "star" } }

    expect(Analytics).to have_received(:capture).with(user, "album_curated", tool: "sticker")
  end

  it "reports it once per album, whichever tools come after" do
    patch memory_album_path(memory), params: { album: { layout: "single_strip" } }
    patch memory_album_path(memory), params: { album: { layout: "two_columns" } }
    patch memory_media_position_path(memory, photos[1]), params: { swap_with: photos[0].id }
    post memory_album_stickers_path(memory), params: { sticker: { position: "center", catalog_key: "star" } }

    expect(Analytics).to curations.once
  end

  it "reports each album's first curation on its own" do
    other = create(:memory, user:)
    create(:media, album: other.album)

    patch memory_album_path(memory), params: { album: { layout: "single_strip" } }
    patch memory_album_path(other), params: { album: { layout: "single_strip" } }

    expect(Analytics).to curations.twice
  end

  it "doesn't count a tap that changes nothing, or a value refused" do
    patch memory_album_path(memory), params: { album: { layout: "two_columns" } }
    patch memory_album_path(memory), params: { album: { brightness: 300 } }

    expect(Analytics).not_to curations
    expect(memory.album.reload.curated_at).to be_nil
  end
end
