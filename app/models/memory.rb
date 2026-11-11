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

  # The title is the only thing the person has to provide: asking for more would turn "save it
  # quickly before I forget" into a form.
  validates :title, presence: true

  # The timeline's order: most recent happening first. happened_on, never created_at — a July
  # trip saved in September belongs in July. id only breaks ties between memories of the same
  # day, so the order is stable from one load to the next.
  scope :chronologically, -> { order(happened_on: :desc, id: :desc) }

  # Loads each memory's cover photo with its file and derivative in the same few queries, so a
  # list of memories costs no query per card.
  scope :with_cover, -> { includes(album: { cover: Media::FILE_PRELOAD }) }

  before_validation :default_happened_on_to_today

  # Every memory has an album from birth: a domain invariant, so it lives here rather than in a
  # controller — no creation path (form, console, seed, spec) can produce a memory without one.
  after_create :create_album!

  private

  # happened_on is what every product query orders and filters by, so a memory without one
  # would have no place in the timeline. Left blank, it starts as today — the person can come
  # back and set the real date later.
  def default_happened_on_to_today
    self.happened_on ||= Date.current
  end
end
