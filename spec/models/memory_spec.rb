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
  describe ".chronologically" do
    it "orders by the date it happened on, most recent first, regardless of when it was saved" do
      july = create(:memory, happened_on: Date.new(2026, 7, 12))
      september = create(:memory, happened_on: Date.new(2026, 9, 3))
      march = create(:memory, happened_on: Date.new(2025, 3, 1))

      expect(Memory.chronologically).to eq([ september, july, march ])
    end

    it "keeps memories of the same day in a stable order" do
      first = create(:memory, happened_on: Date.new(2026, 7, 12))
      second = create(:memory, happened_on: Date.new(2026, 7, 12))

      expect(Memory.chronologically).to eq([ second, first ])
    end
  end

  describe ".matching" do
    let!(:trip) { create(:memory, title: "Férias em Pirenópolis", description: "Cachoeiras com as amigas.", location: "Goiás") }
    let!(:party) { create(:memory, title: "Aniversário da vó", description: "Bolo de fubá.", location: "Jataí, GO") }

    it "finds the term in the title, the description or the location" do
      expect(Memory.matching("pirenópolis")).to eq([ trip ])
      expect(Memory.matching("fubá")).to eq([ party ])
      expect(Memory.matching("jataí")).to eq([ party ])
    end

    it "ignores case" do
      expect(Memory.matching("ANIVERSÁRIO")).to eq([ party ])
    end

    it "requires the accents to match" do
      expect(Memory.matching("ferias")).to be_empty
    end

    it "treats % and _ as plain characters, not wildcards" do
      expect(Memory.matching("%")).to be_empty
      expect(Memory.matching("_")).to be_empty
    end

    it "ignores spaces around the term" do
      expect(Memory.matching("  fubá ")).to eq([ party ])
    end

    it "matches everything when the term is blank" do
      expect(Memory.matching("")).to contain_exactly(trip, party)
      expect(Memory.matching(nil)).to contain_exactly(trip, party)
    end

    it "finds memories without a description or location" do
      bare = create(:memory, title: "Pôr do sol", description: nil, location: nil)

      expect(Memory.matching("sol")).to eq([ bare ])
    end
  end

  describe ".with_cover" do
    it "loads each memory's cover so reading it costs no further query" do
      memory = create(:memory)
      create(:media, album: memory.album)

      loaded = Memory.with_cover.find(memory.id)

      expect(loaded.album.association(:cover)).to be_loaded
      expect(loaded.album.cover.file.association(:blob)).to be_loaded
    end
  end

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
