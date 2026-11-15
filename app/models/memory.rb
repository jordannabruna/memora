# == Schema Information
#
# Table name: memories
#
#  id          :bigint           not null, primary key
#  description :text
#  favorite    :boolean          default(FALSE), not null
#  happened_on :date             not null
#  location    :string
#  title       :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  category_id :bigint
#  user_id     :bigint           not null
#
# Indexes
#
#  index_memories_on_category_id              (category_id)
#  index_memories_on_user_id                  (user_id)
#  index_memories_on_user_id_and_happened_on  (user_id,happened_on)
#
# Foreign Keys
#
#  fk_rails_...  (category_id => categories.id) ON DELETE => nullify
#  fk_rails_...  (user_id => users.id)
#

# A moment the user wants to keep: what happened, when, where, and (through its album) the photos.
# It's the product's central aggregate — always reached through Current.user.memories, never a
# global Memory.find, so another user's memory simply isn't there.
class Memory < ApplicationRecord
  belongs_to :user
  # Optional: most memories are saved on impulse and never classified, and that is a normal,
  # permanent state — nothing may require a category or treat its absence as pending.
  belongs_to :category, optional: true
  has_one :album, dependent: :destroy

  # The title is the only thing the person has to provide: asking for more would turn "save it
  # quickly before I forget" into a form.
  validates :title, presence: true
  validate :category_belongs_to_user
  validate :new_category_is_valid

  # A category typed in the memory form, created together with the memory: the person creates a
  # category at the moment it's missing, without leaving the form. When the name already exists
  # (ignoring case), the memory joins that category instead of failing on a duplicate.
  attr_accessor :new_category_name, :new_category_color

  # The timeline's order: most recent happening first. happened_on, never created_at — a July
  # trip saved in September belongs in July. id only breaks ties between memories of the same
  # day, so the order is stable from one load to the next.
  scope :chronologically, -> { order(happened_on: :desc, id: :desc) }

  # Loads each memory's cover photo with its file and derivative in the same few queries, so a
  # list of memories costs no query per card.
  scope :with_cover, -> { includes(album: { cover: Media::FILE_PRELOAD }) }

  # The memories whose title, description or location contains the term, ignoring case — for the
  # person who remembers a word but not when it happened. A blank term matches everything, so the
  # timeline can always pass the search through. Plain ILIKE, with no search gem or Postgres
  # extension: a personal collection of a few hundred memories costs less to scan than a full-text
  # index costs to maintain. Accents must match ("ferias" doesn't find "férias"), a decision
  # recorded in sc-193 and the first candidate for improvement if real use asks for it.
  # The memories marked as favorites, when only those are asked for; otherwise every memory. The
  # cheapest way back to a memory: marking the ones the person wants to find again and again.
  scope :favorites, ->(only = true) { only ? where(favorite: true) : all }

  scope :matching, ->(term) {
    next all if term.blank?

    pattern = "%#{sanitize_sql_like(term.strip)}%"
    where("memories.title ILIKE :pattern OR memories.description ILIKE :pattern OR memories.location ILIKE :pattern", pattern:)
  }

  # The memories filed under the category, or every memory when there's none to filter by.
  scope :in_category, ->(category) { category ? where(category:) : all }

  # The memories that happened from one date to another, either end open — by happened_on, like
  # every product query, never created_at. Without dates, every memory.
  scope :happened_between, ->(from, to) { from || to ? where(happened_on: from..to) : all }

  before_validation :default_happened_on_to_today
  before_validation :assign_new_category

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

  # A new category typed in the form wins over the one picked among the existing ones: filling it
  # in is the more deliberate act.
  def assign_new_category
    return if new_category_name.blank? || user.nil?

    self.category = user.categories.named(new_category_name) ||
      user.categories.build(name: new_category_name, color: new_category_color.presence || Category::COLORS.keys.first)
  end

  # A memory may only point at a category of its own user. A forged category_id — another
  # person's, or one that doesn't exist — gets the same error, so the answer never reveals
  # whether that id exists.
  def category_belongs_to_user
    return if category_id.nil? && category.nil?
    return if category&.user_id == user_id

    errors.add(:category, :invalid)
  end

  # Brings the new category's problems (a name too long, a color outside the palette) onto the
  # form's field, instead of the memory being saved with no category.
  def new_category_is_valid
    return unless category&.new_record?

    category.validate
    category.errors.each { |error| errors.add(:new_category_name, error.message) }
  end
end
