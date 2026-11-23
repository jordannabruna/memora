require "rails_helper"
# Fugit (a Solid Queue dependency) is only loaded lazily, so require it for the schedule check.
require "fugit"

RSpec.describe EraseDueAccountsJob, type: :job do
  include ActiveJob::TestHelper

  it "erases each account whose regret window is over, through the same job as deleting right away" do
    due = create(:user, deletion_requested_at: 31.days.ago)

    expect { described_class.perform_now }.to have_enqueued_job(EraseAccountJob).with(due).exactly(:once)
  end

  it "leaves alone accounts still inside the window and accounts that never asked" do
    create(:user, deletion_requested_at: 29.days.ago)
    create(:user)

    expect { described_class.perform_now }.not_to have_enqueued_job(EraseAccountJob)
  end

  it "leaves no residue of a due account once its job runs" do
    due = create(:user, deletion_requested_at: 31.days.ago)
    create(:memory, user: due)

    perform_enqueued_jobs { described_class.perform_now }

    expect(User.exists?(due.id)).to be(false)
    expect(Memory.count).to eq(0)
  end

  it "is scheduled in Solid Queue's recurring tasks for production" do
    task = Rails.application.config_for(:recurring, env: "production").fetch(:erase_due_accounts)

    expect(task[:class].constantize).to eq(described_class)
    expect(Fugit.parse(task[:schedule])).to be_a(Fugit::Cron)
  end
end
