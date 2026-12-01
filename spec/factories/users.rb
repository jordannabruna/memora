# == Schema Information
#
# Table name: users
#
#  id                    :bigint           not null, primary key
#  avatar_url            :string
#  deletion_requested_at :datetime
#  email                 :string           not null
#  google_uid            :string           not null
#  name                  :string
#  tutorial_seen_at      :datetime
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
# Indexes
#
#  index_users_on_deletion_requested_at  (deletion_requested_at)
#  index_users_on_google_uid             (google_uid) UNIQUE
#

FactoryBot.define do
  factory :user do
    name { "Ana Souza" }
    sequence(:email) { |n| "ana#{n}@example.com" }
    sequence(:google_uid) { |n| "google-uid-#{n}" }
    avatar_url { "https://lh3.googleusercontent.com/a/default-avatar" }
    # Most specs are about someone already using the product; :new_to_memora is the one who isn't.
    tutorial_seen_at { 1.day.ago }

    # Hasn't been through the first-use tutorial yet, like an account created on its first sign-in.
    trait :new_to_memora do
      tutorial_seen_at { nil }
    end

    # Waiting out the regret window, requested just now.
    trait :pending_deletion do
      deletion_requested_at { Time.current }
    end
  end
end
