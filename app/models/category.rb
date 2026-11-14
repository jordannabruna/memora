# == Schema Information
#
# Table name: categories
#
#  id         :bigint           not null, primary key
#  color      :string           not null
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_categories_on_user_id_and_lower_name  (user_id, lower((name)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#

# A person's own way of grouping memories — "Viagens", "Família", "Faculdade" — with a color that
# lets it show on the timeline without taking space with text. A model of the user's, not a fixed
# enum: creating "Faculdade" must not need a deploy. Always optional on a memory, and created from
# the memory form at the moment it's missing, never from a screen of its own.
class Category < ApplicationRecord
  # The tones a category can take, from the prototype's category pills and the design system's
  # palette. pill/text are the label's background and text (readable at the pill's small size);
  # swatch is the stronger tone of the timeline's dot and the color picker, where the pale
  # background alone would barely show.
  COLORS = {
    "amber" => { swatch: "#E8A83C", pill: "#FDE8C4", text: "#A85E18" },
    "sand" => { swatch: "#8B7055", pill: "#F3ECD9", text: "#6B5744" },
    "blush" => { swatch: "#E0897A", pill: "#FAE8E4", text: "#A83D30" },
    "coral" => { swatch: "#C96050", pill: "#F0C4BB", text: "#A83D30" },
    "sage" => { swatch: "#6E957A", pill: "#DCE9DE", text: "#335240" },
    "stone" => { swatch: "#4A3C30", pill: "#E8E4DE", text: "#4A3C30" }
  }.freeze

  # The longest name a pill shows comfortably on a 375px screen.
  NAME_MAX_LENGTH = 30

  belongs_to :user
  # nullify, never destroy: deleting a category is an act of organizing, and it must not cost the
  # person a single memory. The memories stay, just without a category.
  has_many :memories, dependent: :nullify

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH },
    uniqueness: { scope: :user_id, case_sensitive: false }
  validates :color, inclusion: { in: COLORS.keys }

  attribute :color, default: COLORS.keys.first

  # The person's categories in the order the form lists them.
  scope :alphabetically, -> { order(Arel.sql("lower(name)")) }

  # The person's category with this name, ignoring case and extra spaces, or nil.
  def self.named(name)
    find_by("lower(name) = ?", name.to_s.squish.downcase)
  end

  # This category's tones (swatch, pill, text), for the views to paint it.
  def palette
    COLORS.fetch(color)
  end
end
