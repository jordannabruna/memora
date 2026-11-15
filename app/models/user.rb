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

# A person with a Memora account. Google is the only identity provider — google_uid, not email,
# is what identifies the same person across logins (see the class method below).
class User < ApplicationRecord
  # destroy, not delete_all: the cascade will reach photo attachments, and skipping callbacks
  # would leave their files billed in the bucket.
  has_many :memories, dependent: :destroy
  # destroy, so deleting the account leaves no category behind; the memories go with their own
  # cascade above.
  has_many :categories, dependent: :destroy

  # The longest display name the profile accepts; it still fits the timeline's greeting on a phone.
  NAME_MAX_LENGTH = 60

  normalizes :name, with: ->(name) { name.squish }

  validates :email, presence: true
  validates :google_uid, presence: true, uniqueness: true
  validates :name, length: { maximum: NAME_MAX_LENGTH }
  # Only when the person edits it on the profile: an account may arrive from Google without a
  # name, but whoever edits it can't leave it blank.
  validates :name, presence: true, on: :profile

  # Finds the account by google_uid (present since the first login) or creates it, refreshing
  # email and avatar every time so a change on Google's side is reflected here too. The name comes
  # from Google only when the account has none yet: the person can change it on the profile, and
  # whoever changed it here outranks Google on the next login.
  def self.from_omniauth(auth)
    user = find_or_initialize_by(google_uid: auth.uid)
    user.name = auth.info.name if user.name.blank?
    user.email = auth.info.email
    user.avatar_url = auth.info.image
    user.save!
    user
  end

  # How many memories the person has kept — the size of what they built, shown on the profile and
  # weighed by the account deletion's confirmation.
  def memories_count
    memories.count
  end

  # How many photos the person has across all their albums, in one query.
  def media_count
    Media.joins(album: :memory).where(memories: { user_id: id }).count
  end
end
