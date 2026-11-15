require "rails_helper"

RSpec.describe AvatarComponent, type: :component do
  it "shows Google's avatar, decorative and without a referrer" do
    user = build(:user, avatar_url: "https://lh3.googleusercontent.com/a/photo.jpg")

    render_inline(described_class.new(user:, size: 36))

    image = page.find("img")
    expect(image[:src]).to eq("https://lh3.googleusercontent.com/a/photo.jpg")
    expect(image[:alt]).to eq("")
    expect(image[:referrerpolicy]).to eq("no-referrer")
  end

  it "falls back to the name's first letter without an avatar" do
    render_inline(described_class.new(user: build(:user, name: "ana Souza", avatar_url: nil), size: 80))

    expect(page).to have_no_css("img")
    expect(page).to have_css("span[aria-hidden='true']", text: "A")
  end
end
