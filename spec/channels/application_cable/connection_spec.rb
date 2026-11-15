require "rails_helper"

RSpec.describe ApplicationCable::Connection, type: :channel do
  it "connects the signed-in person, identified by the session" do
    user = create(:user)

    connect "/cable", session: { user_id: user.id }

    expect(connection.current_user).to eq(user)
  end

  it "refuses a connection without a signed-in person" do
    expect { connect "/cable" }.to have_rejected_connection
  end
end
