require "rails_helper"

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
RSpec.describe Memory, type: :model do
  it "has a valid factory" do
    expect(build(:memory)).to be_valid
  end

  it "requires a title" do
    expect(build(:memory, title: "")).not_to be_valid
  end

  it "defaults the date it happened on to today when none is given" do
    memory = build(:memory, happened_on: nil)

    expect(memory).to be_valid
    expect(memory.happened_on).to eq(Date.current)
  end

  it "keeps the date it happened on when one is given" do
    memory = build(:memory, happened_on: Date.new(2026, 7, 12))

    memory.valid?

    expect(memory.happened_on).to eq(Date.new(2026, 7, 12))
  end

  it "belongs to a user" do
    expect(build(:memory, user: nil)).not_to be_valid
  end

  it "treats description and location as optional" do
    expect(build(:memory, description: nil, location: nil)).to be_valid
  end

  it "creates its album together with it, with neutral presentation defaults" do
    memory = create(:memory)

    expect(memory.album).to be_persisted
    expect(memory.album).to have_attributes(
      layout: "two_columns", filter: "original", brightness: 0, contrast: 0, saturation: 0
    )
  end

  it "creates the album no matter the creation path" do
    memory = Memory.create!(user: create(:user), title: "Pelo console", happened_on: Date.current)

    expect(memory.reload.album).to be_present
  end

  it "destroys its album with it" do
    memory = create(:memory)

    expect { memory.destroy }.to change(Album, :count).by(-1)
  end

  it "has no latitude or longitude: location is free text (docs/kickoff.md §13)" do
    expect(described_class.column_names).not_to include("latitude", "longitude")
  end
end
