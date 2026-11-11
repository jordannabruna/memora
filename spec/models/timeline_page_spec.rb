require "rails_helper"

RSpec.describe TimelinePage, type: :model do
  before { stub_const("TimelinePage::PER_PAGE", 2) }

  let(:user) { create(:user) }

  # Five memories, one per month from May to September 2026, saved in shuffled order.
  let!(:memories) do
    [ 7, 5, 9, 6, 8 ].map { |month| create(:memory, user:, happened_on: Date.new(2026, month, 10)) }
      .sort_by(&:happened_on).reverse
  end

  def page(number, **options)
    described_class.new(user.memories, page: number, **options)
  end

  it "slices the memories in chronological order, a page at a time" do
    expect(page(1).memories).to eq(memories[0, 2])
    expect(page(2).memories).to eq(memories[2, 2])
    expect(page(3).memories).to eq(memories[4, 1])
  end

  it "points to the next page while there is one, and to none at the end" do
    expect(page(1).next_page).to eq(2)
    expect(page(2).next_page).to eq(3)
    expect(page(3).next_page).to be_nil
  end

  it "has no next page when everything fits exactly" do
    memories.last(3).each(&:destroy)

    expect(page(1).memories.size).to eq(2)
    expect(page(1).next_page).to be_nil
  end

  it "treats a missing or invalid page as the first" do
    expect(page(nil).number).to eq(1)
    expect(page("0").number).to eq(1)
    expect(page("abc").number).to eq(1)
  end

  it "includes every page up to this one when loading from the start" do
    expect(page(2, from_start: true).memories).to eq(memories[0, 4])
    expect(page(2, from_start: true).next_page).to eq(3)
  end

  it "knows the month the previous page stopped in" do
    expect(page(1).continued_month).to be_nil
    expect(page(2).continued_month).to eq(Date.new(2026, 8, 1))
  end

  it "pages through whatever scope it is given, not the person's whole list" do
    scoped = described_class.new(user.memories.where(happened_on: ..Date.new(2026, 6, 30)), page: 1)

    expect(scoped.memories.map(&:happened_on)).to eq([ Date.new(2026, 6, 10), Date.new(2026, 5, 10) ])
    expect(scoped.next_page).to be_nil
  end
end
