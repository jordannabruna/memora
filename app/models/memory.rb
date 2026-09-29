# == Schema Information
#
# Table name: memories
#
#  id          :bigint           not null, primary key
#  description :text
#  happened_on :date             not null
#  location    :string
#  title       :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  user_id     :bigint           not null
#
# Indexes
#
#  index_memories_on_user_id                  (user_id)
#  index_memories_on_user_id_and_happened_on  (user_id,happened_on)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#

# A moment the user wants to keep: what happened, when, where, and (through its album) the photos.
# It's the product's central aggregate — always reached through Current.user.memories, never a
# global Memory.find, so another user's memory simply isn't there.
class Memory < ApplicationRecord
  belongs_to :user
  has_one :album, dependent: :destroy

  # happened_on is what every product query orders and filters by, so a memory without one
  # would have no place in the timeline.
  validates :title, :happened_on, presence: true

  # Every memory has an album from birth: a domain invariant, so it lives here rather than in a
  # controller — no creation path (form, console, seed, spec) can produce a memory without one.
  after_create :create_album!
end
