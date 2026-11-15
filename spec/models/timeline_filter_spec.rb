require "rails_helper"

RSpec.describe TimelineFilter do
  let(:user) { create(:user) }
  let(:viagens) { create(:category, user:, name: "Viagens") }

  def filter(params = {})
    described_class.new(user, ActionController::Parameters.new(params))
  end

  describe "#memories" do
    let!(:trip) { create(:memory, user:, title: "Praia em julho", category: viagens, happened_on: Date.new(2026, 7, 12)) }
    let!(:party) { create(:memory, user:, title: "Aniversário", happened_on: Date.new(2026, 9, 3)) }
    let!(:old_trip) { create(:memory, user:, title: "Praia antiga", category: viagens, happened_on: Date.new(2025, 1, 20)) }

    it "is every memory of the person when nothing is applied" do
      create(:memory, title: "De outra pessoa")

      expect(filter.memories).to contain_exactly(trip, party, old_trip)
    end

    it "narrows to a category" do
      expect(filter(category: viagens.id.to_s).memories).to contain_exactly(trip, old_trip)
    end

    it "narrows to a period of whole months, by the day it happened" do
      expect(filter(from: "2026-07", to: "2026-07").memories).to eq([ trip ])
      expect(filter(from: "2026-08").memories).to eq([ party ])
      expect(filter(to: "2025-12").memories).to eq([ old_trip ])
    end

    it "narrows to the favorites only when favorites is 1" do
      trip.update!(favorite: true)

      expect(filter(favorites: "1").memories).to eq([ trip ])
      expect(filter(favorites: "yes").memories).to contain_exactly(trip, party, old_trip)
    end

    it "combines the favorites with category and period in one query" do
      trip.update!(favorite: true)
      old_trip.update!(favorite: true)
      party.update!(favorite: true)

      result = filter(favorites: "1", category: viagens.id.to_s, from: "2026-01")

      expect(result.memories).to eq([ trip ])
      expect(result.memories.to_sql.scan("SELECT").size).to eq(1)
    end

    it "combines search, category and period in one query" do
      result = filter(q: "praia", category: viagens.id.to_s, from: "2026-01")

      expect(result.memories).to eq([ trip ])
      expect(result.memories.to_sql.scan("SELECT").size).to eq(1)
    end

    it "ignores another person's category" do
      other = create(:category)

      result = filter(category: other.id.to_s)

      expect(result.category).to be_nil
      expect(result.memories).to contain_exactly(trip, party, old_trip)
    end
  end

  describe "the period" do
    it "swaps months given backwards" do
      result = filter(from: "2026-09", to: "2026-07")

      expect([ result.from, result.to ]).to eq([ Date.new(2026, 7, 1), Date.new(2026, 9, 1) ])
    end

    it "ignores anything that isn't a month" do
      expect(filter(from: "2026-13", to: "julho").period?).to be(false)
      expect(filter(from: [ "2026-07" ]).period?).to be(false)
    end
  end

  describe "#to_params" do
    it "carries only what is applied, with changes on top and never the page" do
      result = filter(q: "praia", category: viagens.id.to_s, from: "2026-07", to: "", page: "3")

      expect(result.to_params).to eq(q: "praia", category: viagens.id, from: "2026-07")
      expect(result.to_params(category: nil, from: nil)).to eq(q: "praia")
    end

    it "carries the favorites as 1, and drops them when turned off" do
      result = filter(favorites: "1")

      expect(result.to_params).to eq(favorites: "1")
      expect(result.to_params(favorites: nil)).to eq({})
    end
  end

  describe "#applied_filters" do
    it "names the kinds of filter applied, not their values" do
      expect(filter(category: viagens.id.to_s, to: "2026-07").applied_filters).to eq(%w[category period])
      expect(filter(favorites: "1", from: "2026-07").applied_filters).to eq(%w[period favorites])
      expect(filter(q: "praia").applied_filters).to be_empty
    end
  end
end
