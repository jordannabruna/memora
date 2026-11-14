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

  validates :email, presence: true
  validates :google_uid, presence: true, uniqueness: true

  # Finds the account by google_uid (present since the first login) or creates it, refreshing
  # name/email/avatar every time so a profile change on Google's side is reflected here too.
  def self.from_omniauth(auth)
    user = find_or_initialize_by(google_uid: auth.uid)
    user.name = auth.info.name
    user.email = auth.info.email
    user.avatar_url = auth.info.image
    user.save!
    user
  end
end
