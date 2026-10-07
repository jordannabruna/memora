require "rails_helper"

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
RSpec.describe Album, type: :model do
  let(:album) { create(:memory).album }

  it "belongs to exactly one memory" do
    expect { Album.create!(memory: album.memory) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "accepts only the known layouts" do
    album.layout = "carousel"

    expect(album).not_to be_valid
  end

  it "accepts only the known filters" do
    album.filter = "vintage"

    expect(album).not_to be_valid
  end

  it "keeps Active Record's own .none, with original as the neutral filter" do
    expect(Album.none).to be_a(ActiveRecord::Relation)
    expect(album).to be_filter_original
  end
end
