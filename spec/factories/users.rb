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

FactoryBot.define do
  factory :user do
    name { "Ana Souza" }
    sequence(:email) { |n| "ana#{n}@example.com" }
    sequence(:google_uid) { |n| "google-uid-#{n}" }
    avatar_url { "https://lh3.googleusercontent.com/a/default-avatar" }
  end
end
