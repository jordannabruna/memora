require "rails_helper"

RSpec.describe EraseAccountJob, type: :job do
  it "erases the account through its single path" do
    user = create(:user)
    allow(user).to receive(:erase!)

    described_class.perform_now(user)

    expect(user).to have_received(:erase!)
  end

  it "is discarded when the account is already gone" do
    user = create(:user)
    job = described_class.new(user)
    user.destroy!

    expect { job.perform_now }.not_to raise_error
  end
end
