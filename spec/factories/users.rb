FactoryBot.define do
  factory :user do
    name { "Ana Souza" }
    sequence(:email) { |n| "ana#{n}@example.com" }
    sequence(:google_uid) { |n| "google-uid-#{n}" }
    avatar_url { "https://lh3.googleusercontent.com/a/default-avatar" }
  end
end
