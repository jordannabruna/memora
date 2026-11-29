require "rails_helper"

RSpec.describe AvatarComponent, type: :component do
  let(:user) { create(:user, name: "ana Souza", avatar_url: "https://lh3.googleusercontent.com/a/photo.jpg") }

  it "shows the app's own copy of the avatar, never Google's URL" do
    user.avatar.attach(io: file_fixture("photo.jpg").open, filename: "avatar", content_type: "image/jpeg")
    user.avatar.variant(:thumb).processed

    render_inline(described_class.new(user:, size: 36))

    image = page.find("img")
    expect(image[:src]).to include("/rails/active_storage/representations/")
    expect(image[:alt]).to eq("")
    expect(page.native.to_html).not_to include("googleusercontent")
  end

  it "falls back to the name's first letter while there is no copy" do
    render_inline(described_class.new(user:, size: 80))

    expect(page).to have_no_css("img")
    expect(page).to have_css("span[aria-hidden='true']", text: "A")
  end

  it "keeps the saved name's letter while a refused name is on screen" do
    user.name = ""

    render_inline(described_class.new(user:, size: 80))

    expect(page).to have_css("span[aria-hidden='true']", text: "A")
  end

  it "keeps the fallback while the copy's derivative is being generated" do
    user.avatar.attach(io: file_fixture("photo.jpg").open, filename: "avatar", content_type: "image/jpeg")

    render_inline(described_class.new(user:, size: 36))

    expect(page).to have_no_css("img")
  end
end
