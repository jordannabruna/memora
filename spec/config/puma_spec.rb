require "rails_helper"
require "puma/configuration"

RSpec.describe "config/puma.rb" do
  # Puma's settings as config/puma.rb leaves them, under the given environment variables.
  def puma_options(env)
    Puma::Configuration.new({}, {}, env) { |config| config.load Rails.root.join("config/puma.rb").to_s }.tap(&:clamp).options
  end

  it "runs a single process even when WEB_CONCURRENCY asks for a cluster, as it was set on Render" do
    expect(puma_options("WEB_CONCURRENCY" => "2")[:workers]).to eq(0)
  end
end
