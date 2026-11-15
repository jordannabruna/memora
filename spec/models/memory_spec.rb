require "rails_helper"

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

  describe "category" do
    let(:user) { create(:user) }

    it "is optional" do
      expect(build(:memory, user:, category: nil)).to be_valid
    end

    it "accepts one of the person's own categories" do
      expect(build(:memory, user:, category: create(:category, user:))).to be_valid
    end

    it "refuses another person's category" do
      memory = build(:memory, user:, category: create(:category))

      expect(memory).not_to be_valid
      expect(memory.errors[:category]).to be_present
    end

    it "refuses a category id that doesn't exist" do
      memory = build(:memory, user:, category_id: 0)

      expect(memory).not_to be_valid
      expect(memory.errors[:category]).to be_present
    end

    it "creates a new category typed in the form, with the memory" do
      memory = build(:memory, user:, new_category_name: "Faculdade", new_category_color: "sage")

      expect { memory.save! }.to change(user.categories, :count).by(1)
      expect(memory.category).to have_attributes(name: "Faculdade", color: "sage", user:)
    end

    it "prefers the new category over the one picked" do
      picked = create(:category, user:)
      memory = create(:memory, user:, category: picked, new_category_name: "Faculdade")

      expect(memory.category.name).to eq("Faculdade")
    end

    it "joins the existing category when the new name already exists, ignoring case" do
      viagens = create(:category, user:, name: "Viagens")
      memory = build(:memory, user:, new_category_name: " viagens ")

      expect { memory.save! }.not_to change(Category, :count)
      expect(memory.category).to eq(viagens)
    end

    it "doesn't reuse another person's category with the same name" do
      create(:category, name: "Viagens")

      memory = create(:memory, user:, new_category_name: "Viagens")

      expect(memory.category.user).to eq(user)
    end

    it "reports a new category's problems on its field and saves nothing" do
      memory = build(:memory, user:, new_category_name: "a" * (Category::NAME_MAX_LENGTH + 1))

      expect { memory.save }.not_to change(Category, :count)
      expect(memory.errors[:new_category_name]).to be_present
      expect(memory).not_to be_persisted
    end
  end

  describe ".in_category" do
    it "narrows to the category, or keeps everything without one" do
      category = create(:category)
      filed = create(:memory, user: category.user, category:)
      loose = create(:memory, user: category.user)

      expect(Memory.in_category(category)).to eq([ filed ])
      expect(Memory.in_category(nil)).to contain_exactly(filed, loose)
    end
  end

  describe ".favorites" do
    it "narrows to the favorites when asked, or keeps everything" do
      favorite = create(:memory, favorite: true)
      plain = create(:memory)

      expect(Memory.favorites).to eq([ favorite ])
      expect(Memory.favorites(false)).to contain_exactly(favorite, plain)
    end

    it "starts every memory as not a favorite" do
      expect(create(:memory)).not_to be_favorite
    end
  end

  describe ".happened_between" do
    let!(:july) { create(:memory, happened_on: Date.new(2026, 7, 31)) }
    let!(:august) { create(:memory, happened_on: Date.new(2026, 8, 1)) }

    it "includes both ends" do
      expect(Memory.happened_between(Date.new(2026, 7, 31), Date.new(2026, 8, 1))).to contain_exactly(july, august)
    end

    it "leaves either end open" do
      expect(Memory.happened_between(Date.new(2026, 8, 1), nil)).to eq([ august ])
      expect(Memory.happened_between(nil, Date.new(2026, 7, 31))).to eq([ july ])
      expect(Memory.happened_between(nil, nil)).to contain_exactly(july, august)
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
