# == Schema Information
#
# Table name: albums
#
#  id         :bigint           not null, primary key
#  brightness :integer          default(0), not null
#  contrast   :integer          default(0), not null
#  filter     :string           default("original"), not null
#  layout     :string           default("two_columns"), not null
#  saturation :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  memory_id  :bigint           not null
#
# Indexes
#
#  index_albums_on_memory_id  (memory_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (memory_id => memories.id)
#

# The photo container of a Memory. It has no title of its own (per the TCC's class diagram): every
# attribute is presentation — grid layout, filter, brightness/contrast/saturation — and starts at
# its neutral database default. Editing them is epic 219's job.
class Album < ApplicationRecord
  belongs_to :memory

  # How the photos are arranged in the album's grid.
  enum :layout, { two_columns: "two_columns", highlight_mosaic: "highlight_mosaic", single_strip: "single_strip" },
    prefix: true, validate: true

  # Colour treatment applied in the vips pipeline when generating derivatives, never in CSS.
  # "original" rather than "none": an enum value named none would generate Album.none, which
  # collides with Active Record's own method (docs/kickoff.md, known gotchas).
  enum :filter, { original: "original", black_and_white: "black_and_white", sepia: "sepia" },
    prefix: true, validate: true
end
