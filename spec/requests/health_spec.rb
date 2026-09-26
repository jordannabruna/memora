require "rails_helper"

RSpec.describe "Health check", type: :request do
  it "responds 200 when the database is reachable" do
    get "/up"

    expect(response).to have_http_status(:ok)
  end

  it "responds 503 when the database is unreachable" do
    allow(ActiveRecord::Base.connection).to receive(:execute).and_raise(ActiveRecord::ConnectionNotEstablished)

    get "/up"

    expect(response).to have_http_status(:service_unavailable)
  end
end
