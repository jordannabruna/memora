require "rails_helper"

RSpec.describe "config/initializers/vips.rb" do
  it "keeps libvips from caching operations, which only holds memory here" do
    expect(Vips.cache_max).to eq(0)
  end
end
