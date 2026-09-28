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

# A person with a Memora account. Google is the only identity provider — google_uid, not email,
# is what identifies the same person across logins (see the class method below).
class User < ApplicationRecord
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
