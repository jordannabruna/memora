require "rails_helper"

RSpec.describe EraseAccountJob, type: :job do
  it "erases the account through its single path" do
    user = create(:user, :pending_deletion)
    allow(user).to receive(:erase!)

    described_class.perform_now(user)

    expect(user).to have_received(:erase!)
  end

  it "is discarded when the account was already erased before it started" do
    user = create(:user, :pending_deletion)
    job = described_class.new(user).serialize
    user.destroy!

    expect { ActiveJob::Base.execute(job) }.not_to raise_error
  end

  it "is discarded when the account is erased while it waits for the account's lock" do
    user = create(:user, :pending_deletion)
    User.where(id: user.id).delete_all # gone after the job loaded it

    expect { described_class.perform_now(user) }.not_to raise_error
  end
end
