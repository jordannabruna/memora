require "rails_helper"

RSpec.describe ShrinkOnLoadTransformer do
  let(:photo) { file_fixture("photo.jpg") } # 64×48

  def transform(file, **transformations)
    described_class.new(transformations).transform(File.open(file), format: "jpg") do |output|
      yield Vips::Image.new_from_file(output.path)
    end
  end

  it "is the transformer Active Storage generates variants with" do
    expect(ActiveStorage.variant_transformer).to eq(described_class)
  end

  it "resizes on load instead of decoding the whole original first" do
    expect(Vips::Image).to receive(:thumbnail).and_call_original
    expect(AdjustableVips::Processor).not_to receive(:load_image)

    transform(photo, resize_to_limit: [ 32, 32 ], saver: { strip: true }) do |variant|
      expect([ variant.width, variant.height ]).to eq([ 32, 24 ])
    end
  end

  describe "with an album's adjustment" do
    let(:grid) { { resize_to_limit: [ 32, 32 ], saver: { strip: true } } }

    it "still resizes on load, the adjustment coming after the resize" do
      steps = []
      allow(Vips::Image).to receive(:thumbnail).and_wrap_original do |original, *args, **options|
        steps << :thumbnail
        original.call(*args, **options)
      end
      allow_any_instance_of(AdjustableVips::Processor).to receive(:adjust).and_wrap_original do |original, **factors|
        steps << :adjust
        original.call(**factors)
      end
      expect(AdjustableVips::Processor).not_to receive(:load_image)

      transform(photo, **grid, adjust: { brightness: 1.2, contrast: 1.0, saturation: 1.0 }) do |variant|
        expect([ variant.width, variant.height ]).to eq([ 32, 24 ])
      end
      expect(steps).to eq(%i[thumbnail adjust])
    end

    it "generates a different image from the plain derivative, the original left alone" do
      checksum = Digest::MD5.file(photo).hexdigest
      plain = transform(photo, **grid) { |variant| variant.avg }
      brighter = transform(photo, **grid, adjust: { brightness: 1.3, contrast: 1.0, saturation: 1.0 }) { |variant| variant.avg }
      darker = transform(photo, **grid, adjust: { brightness: 0.7, contrast: 1.0, saturation: 1.0 }) { |variant| variant.avg }

      expect(brighter).to be > plain + 10
      expect(darker).to be < plain - 10
      expect(Digest::MD5.file(photo).hexdigest).to eq(checksum)
    end
  end

  it "still applies the EXIF orientation" do
    rotated = Rails.root.join("tmp", "rotated-#{SecureRandom.hex(4)}.jpg")
    Vips::Image.new_from_file(photo.to_s)
      .mutate { |image| image.set_type!(GObject::GINT_TYPE, "orientation", 6) }
      .jpegsave(rotated.to_s)

    transform(rotated, resize_to_limit: [ 1200, 1200 ], saver: { strip: true }) do |variant|
      expect([ variant.width, variant.height ]).to eq([ 48, 64 ])
    end
  ensure
    FileUtils.rm_f(rotated)
  end
end
