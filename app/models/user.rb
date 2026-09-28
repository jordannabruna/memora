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

class User < ApplicationRecord
  validates :email, presence: true
  validates :google_uid, presence: true, uniqueness: true
end
