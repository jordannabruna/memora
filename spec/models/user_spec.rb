# == Schema Information
#
# Table name: users
#
#  id         :bigint           not null, primary key
#  avatar_url :string
#  email      :string           not null
#  google_uid :string           not null
#  name       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_users_on_google_uid  (google_uid) UNIQUE
#

require "rails_helper"

RSpec.describe User, type: :model do
  it "has a valid factory" do
    expect(build(:user)).to be_valid
  end

  it "requires an email" do
    expect(build(:user, email: nil)).not_to be_valid
  end

  it "requires a google_uid" do
    expect(build(:user, google_uid: nil)).not_to be_valid
  end

  it "requires google_uid to be unique" do
    existing = create(:user)

    expect(build(:user, google_uid: existing.google_uid)).not_to be_valid
  end

  describe "name" do
    it "is squished, and no longer than 60 characters" do
      user = build(:user, name: "  Ana   Souza ")
      expect(user.name).to eq("Ana Souza")

      user.name = "a" * 61
      expect(user).not_to be_valid
    end

    it "may be missing on an account, but not when edited on the profile" do
      user = build(:user, name: nil)

      expect(user).to be_valid
      expect(user.valid?(:profile)).to be(false)
    end
  end

  describe "#memories_count and #media_count" do
    it "count only the person's memories and their photos across every album" do
      user = create(:user)
      first, second = create(:memory, user:), create(:memory, user:)
      2.times { create(:media, album: first.album) }
      create(:media, album: second.album)
      create(:media)

      expect(user.memories_count).to eq(2)
      expect(user.media_count).to eq(3)
    end
  end

  it "destroys its memories, and their albums, with it" do
    user = create(:user)
    create_list(:memory, 2, user: user)

    expect { user.destroy }.to change(Memory, :count).by(-2).and change(Album, :count).by(-2)
  end
end
