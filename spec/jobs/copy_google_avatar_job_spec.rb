require "rails_helper"

RSpec.describe CopyGoogleAvatarJob do
  include ActiveJob::TestHelper

  let(:user) { create(:user) }

  it "copies the avatar into the app's storage" do
    allow_any_instance_of(GoogleAvatar).to receive(:download)
      .and_return(GoogleAvatar::Image.new(io: StringIO.new(file_fixture("photo.jpg").binread), content_type: "image/jpeg"))

    described_class.perform_now(user)

    expect(user.reload.avatar).to be_attached
  end

  it "finishes quietly when the download fails, leaving the account as it was" do
    allow_any_instance_of(GoogleAvatar).to receive(:download).and_return(nil)

    expect { described_class.perform_now(user) }.not_to raise_error
    expect(user.reload.avatar).not_to be_attached
  end

  it "is discarded when the account no longer exists" do
    described_class.perform_later(user)
    user.destroy!

    expect { perform_enqueued_jobs }.not_to raise_error
  end
end
