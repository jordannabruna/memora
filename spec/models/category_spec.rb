require "rails_helper"

RSpec.describe Category, type: :model do
  it "requires a name, at most NAME_MAX_LENGTH characters long" do
    expect(build(:category, name: "")).not_to be_valid
    expect(build(:category, name: "a" * (Category::NAME_MAX_LENGTH + 1))).not_to be_valid
    expect(build(:category, name: "a" * Category::NAME_MAX_LENGTH)).to be_valid
  end

  it "squishes the name" do
    expect(build(:category, name: "  Fim   de semana ").name).to eq("Fim de semana")
  end

  it "only accepts a color of the palette, and starts with its first one" do
    expect(build(:category, color: "#ff0000")).not_to be_valid
    expect(Category.new.color).to eq(Category::COLORS.keys.first)
  end

  it "keeps names unique per person, ignoring case" do
    viagens = create(:category, name: "Viagens")

    expect(build(:category, user: viagens.user, name: "viagens")).not_to be_valid
    expect(build(:category, name: "Viagens")).to be_valid
  end

  it "backs the per-person uniqueness with the database" do
    viagens = create(:category, name: "Viagens")
    duplicate = build(:category, user: viagens.user, name: "VIAGENS")

    expect { duplicate.save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "keeps its memories when deleted, just without a category" do
    category = create(:category)
    memory = create(:memory, user: category.user, category:)

    category.destroy!

    expect(memory.reload.category).to be_nil
  end

  describe ".named" do
    it "finds the category ignoring case and extra spaces" do
      viagens = create(:category, name: "Viagens")

      expect(viagens.user.categories.named("  VIAGENS ")).to eq(viagens)
      expect(viagens.user.categories.named("Família")).to be_nil
    end
  end

  describe ".alphabetically" do
    it "orders by name ignoring case" do
      user = create(:user)
      trabalho = create(:category, user:, name: "trabalho")
      amigos = create(:category, user:, name: "Amigos")

      expect(user.categories.alphabetically).to eq([ amigos, trabalho ])
    end
  end
end
