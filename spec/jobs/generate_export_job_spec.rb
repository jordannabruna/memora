require "rails_helper"

RSpec.describe GenerateExportJob do
  include ActiveJob::TestHelper

  it "builds the export's package" do
    export = create(:export)

    described_class.perform_now(export)

    expect(export.reload).to be_completed
  end

  it "is discarded when the export no longer exists" do
    export = create(:export)
    clear_enqueued_jobs
    described_class.perform_later(export)
    export.destroy!

    expect { perform_enqueued_jobs }.not_to raise_error
  end
end
