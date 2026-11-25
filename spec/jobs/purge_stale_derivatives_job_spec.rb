require "rails_helper"
# Fugit (a Solid Queue dependency) is only loaded lazily, so require it for the schedule check.
require "fugit"

RSpec.describe PurgeStaleDerivativesJob, type: :job do
  include ActiveJob::TestHelper

  let(:album) { create(:memory).album }
  let(:photo) { create(:media, album:) }
  let(:grid_digest) { photo.file.variant(:grid).variation.digest }

  def digests(photo)
    ActiveStorage::VariantRecord.where(blob_id: photo.file.blob_id).pluck(:variation_digest)
  end

  # The look the album has when the derivative is generated, kept as reprocessing left it before it
  # purged anything: the residue this sweep exists for.
  def derivative_under(**values)
    album.update!(**values)
    photo.reload.derivative.processed
  end

  before { photo.file.variant(:grid).processed }

  it "purges the derivatives of looks the album no longer has, with their files, keeping :grid and the current one" do
    stale = [ derivative_under(saturation: 50), derivative_under(filter: "sepia", saturation: 0) ].map { |variant| variant.image.blob }
    current = derivative_under(filter: "original", contrast: 30)

    perform_enqueued_jobs(only: ActiveStorage::PurgeJob) { described_class.perform_now }

    expect(digests(photo)).to contain_exactly(grid_digest, current.variation.digest)
    expect(stale.map { |blob| ActiveStorage::Blob.exists?(blob.id) }).to all(be(false))
    expect(stale.map { |blob| blob.service.exist?(blob.key) }).to all(be(false))
  end

  it "leaves only :grid on the photos of an album back to neutral" do
    derivative_under(brightness: -30)
    album.update!(brightness: 0)

    perform_enqueued_jobs(only: ActiveStorage::PurgeJob) { described_class.perform_now }

    expect(digests(photo)).to eq([ grid_digest ])
  end

  it "keeps a photo's earlier look while its current derivative is still to be generated" do
    earlier = derivative_under(saturation: 50)
    derivative_under(saturation: -20)
    album.update!(saturation: 80)

    expect { described_class.perform_now }.not_to(change { digests(photo).sort })
    expect(Media.find(photo.id).thumbnail.blob).to be_present
    expect(digests(photo)).to include(earlier.variation.digest)
  end

  it "visits only the photos holding more derivatives than their album's look needs" do
    tidy = create(:media, album: create(:memory).album).tap { |other| other.file.variant(:grid).processed }
    derivative_under(saturation: 50)
    derivative_under(saturation: -50)
    visited = []
    allow_any_instance_of(Media).to receive(:purge_stale_derivatives) { |media| visited << media.id }

    described_class.perform_now

    expect(visited).to eq([ photo.id ])
    expect(visited).not_to include(tidy.id)
  end

  it "is scheduled in Solid Queue's recurring tasks for production" do
    task = Rails.application.config_for(:recurring, env: "production").fetch(:purge_stale_derivatives)

    expect(task[:class].constantize).to eq(described_class)
    expect(Fugit.parse(task[:schedule])).to be_a(Fugit::Cron)
  end
end
