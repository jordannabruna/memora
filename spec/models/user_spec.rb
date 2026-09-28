# == Schema Information
#
# Table name: users
#
#  id         :integer          not null, primary key
#  name       :string
#  email      :string           not null
#  google_uid :string           not null
#  avatar_url :string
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
end
