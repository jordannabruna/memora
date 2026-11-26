require "rails_helper"

RSpec.describe StoredVariantRecord do
  let!(:photo) { create(:media) }
  let(:service) { photo.file.blob.service }

  it "is what generates every tracked variant" do
    expect(ActiveStorage::VariantWithRecord.ancestors).to include(described_class)
  end

  # The window that broke the tile of a photo just uploaded: the derivative looked generated to
  # another request while its file wasn't in storage yet.
  it "never lets the variant look generated before its file is in storage" do
    seen = []
    allow_any_instance_of(ActiveStorage::Blob).to receive(:upload_without_unfurling).and_wrap_original do |upload, io|
      seen << Media.includes(Media::FILE_PRELOAD).find(photo.id).derivative_ready?
      upload.call(io)
    end

    variant = photo.file.variant(:grid).processed

    expect(seen).to all(be(false))
    expect(Media.includes(Media::FILE_PRELOAD).find(photo.id)).to be_derivative_ready
    expect(service.exist?(variant.image.blob.key)).to be(true)
    expect(variant.image.blob).to be_persisted
    expect(Vips::Image.new_from_buffer(variant.download, "").width).to be <= 1200
  end

  it "deletes the file it uploaded when another process recorded the same variant first" do
    winner = photo.file.variant(:grid).processed
    keys_before = Dir.glob(File.join(service.root, "**", "*")).select { |path| File.file?(path) }.map { File.basename(it) }

    # A second generation that, like a process racing the first, doesn't see the record yet.
    late = ActiveStorage::VariantWithRecord.new(photo.file.blob.reload, winner.variation)
    allow(late).to receive(:record).and_return(nil)
    late.processed

    keys_after = Dir.glob(File.join(service.root, "**", "*")).select { |path| File.file?(path) }.map { File.basename(it) }
    expect(keys_after).to match_array(keys_before)
    expect(photo.file.blob.variant_records.count).to eq(1)
    expect(service.exist?(winner.image.blob.key)).to be(true)
  end

  it "deletes the file it uploaded when recording the variant fails" do
    allow_any_instance_of(ActiveStorage::VariantRecord).to receive(:save!).and_raise(ActiveRecord::RecordInvalid)
    uploaded = []
    allow_any_instance_of(ActiveStorage::Blob).to receive(:upload_without_unfurling).and_wrap_original do |upload, io|
      uploaded << upload.receiver.key
      upload.call(io)
    end

    expect { photo.file.variant(:grid).processed }.to raise_error(ActiveRecord::RecordInvalid)

    expect(uploaded.size).to eq(1)
    expect(service.exist?(uploaded.first)).to be(false)
  end
end
