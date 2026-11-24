require "rails_helper"

RSpec.describe AdjustableVips do
  # One row of pixels, each [R, G, B] — enough to check the math value by value.
  def pixels(*colors)
    Vips::Image.new_from_array([ colors.flatten ]).cast(:uchar).bandfold(factor: 3).copy(interpretation: :srgb)
  end

  def adjust(image, brightness: 1, contrast: 1, saturation: 1, **tone)
    described_class::Processor.new(image).adjust(brightness:, contrast:, saturation:, **tone)
  end

  def values(image)
    image.to_a.first
  end

  let(:photo) { Vips::Image.new_from_file(file_fixture("photo.jpg").to_s) }

  it "is image_processing's libvips builder, with the adjustment as one more operation" do
    pipeline = described_class.source(file_fixture("photo.jpg").to_s)
      .resize_to_limit(32, 32).adjust(brightness: 1.2, contrast: 1, saturation: 1)

    expect(pipeline.call(save: false).width).to eq(32)
  end

  it "changes nothing when every factor is 1" do
    expect(adjust(photo).to_a).to eq(photo.to_a)
  end

  it "multiplies every channel by the brightness, as CSS brightness() does" do
    expect(values(adjust(pixels([ 100, 150, 200 ]), brightness: 1.2))).to eq([ [ 120, 180, 240 ] ])
    expect(values(adjust(pixels([ 100, 150, 200 ]), brightness: 0.5))).to eq([ [ 50, 75, 100 ] ])
  end

  it "stretches the channels away from mid-grey with the contrast, as CSS contrast() does" do
    expect(values(adjust(pixels([ 100, 128, 200 ]), contrast: 1.5))).to eq([ [ 86, 128, 236 ] ])
    expect(values(adjust(pixels([ 100, 128, 200 ]), contrast: 0.5))).to eq([ [ 114, 128, 164 ] ])
  end

  it "mixes each pixel with its own grey by the saturation, as CSS saturate() does" do
    grey = values(adjust(pixels([ 200, 100, 50 ]), saturation: 0)).first

    expect(grey.uniq.size).to eq(1)
    expect(grey.first).to eq((0.213 * 200 + 0.715 * 100 + 0.072 * 50).round)
    expect(values(adjust(pixels([ 120, 120, 120 ]), saturation: 2))).to eq([ [ 120, 120, 120 ] ])

    vivid = values(adjust(pixels([ 200, 100, 50 ]), saturation: 1.5)).first
    expect(vivid.max - vivid.min).to be > 150
  end

  it "tones the photo with the sepia matrix of the Filter Effects spec, as CSS sepia() does" do
    # 0.393·200 + 0.769·100 + 0.189·50, 0.349·200 + 0.686·100 + 0.168·50, 0.272·200 + 0.534·100 + 0.131·50
    expect(values(adjust(pixels([ 200, 100, 50 ]), sepia: 1))).to eq([ [ 165, 147, 114 ] ])
    # Red and green rows add up to more than 1: a light grey warms up and clips, as in the browser.
    expect(values(adjust(pixels([ 240, 240, 240 ]), sepia: 1))).to eq([ [ 255, 255, 225 ] ])
    # Half the amount is halfway between the photo and the full tone.
    expect(values(adjust(pixels([ 200, 100, 50 ]), sepia: 0.5))).to eq([ [ 182, 123, 82 ] ])
  end

  it "changes nothing without a tone, the default" do
    expect(adjust(photo, sepia: 0).to_a).to eq(photo.to_a)
  end

  it "tones before the adjustments, so the saturation makes the sepia fainter or deeper" do
    toned = values(adjust(pixels([ 200, 100, 50 ]), sepia: 1)).first
    faded = values(adjust(pixels([ 200, 100, 50 ]), sepia: 1, saturation: 0)).first

    # Saturation 0 turns the toned pixel into its own grey, not the sepia of a grey pixel.
    expect(faded.uniq.size).to eq(1)
    expect(faded.first).to eq((0.213 * toned[0] + 0.715 * toned[1] + 0.072 * toned[2]).round)
    expect(values(adjust(pixels([ 200, 100, 50 ]), sepia: 1, brightness: 0.6))).to eq([ [ 99, 88, 68 ] ])
  end

  it "clips at black and white after each step, like the browser" do
    expect(values(adjust(pixels([ 240, 10, 128 ]), brightness: 1.5))).to eq([ [ 255, 15, 192 ] ])
    # 240 clips to 255 before the contrast, which then pulls it down from there.
    expect(values(adjust(pixels([ 240, 10, 128 ]), brightness: 1.5, contrast: 0.5))).to eq([ [ 191, 71, 160 ] ])
  end

  it "keeps the transparency as it was" do
    image = pixels([ 100, 150, 200 ]).bandjoin(Vips::Image.new_from_array([ [ 77 ] ]).cast(:uchar))

    expect(values(adjust(image, brightness: 1.2, saturation: 0.5)).first.last).to eq(77)
  end

  it "takes a greyscale photo and a 16-bit one, giving back 8-bit color" do
    greyscale = adjust(photo.colourspace(:b_w), brightness: 1.2)
    deep = adjust(photo.colourspace(:rgb16), brightness: 1.2)

    expect([ greyscale.bands, greyscale.format, greyscale.interpretation ]).to eq([ 3, :uchar, :srgb ])
    expect([ deep.bands, deep.format ]).to eq([ 3, :uchar ])
    expect(deep.avg).to be_within(1).of(adjust(photo, brightness: 1.2).avg)
  end
end
