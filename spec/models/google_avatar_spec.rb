require "rails_helper"

RSpec.describe GoogleAvatar do
  let(:url) { "https://lh3.googleusercontent.com/a/photo.jpg" }
  let(:jpeg) { file_fixture("photo.jpg").binread }

  # Answers the avatar request with this response, recording that a request was made.
  def respond_with(response)
    allow(Net::HTTP).to receive(:start).and_return(response)
  end

  def success(body)
    Net::HTTPOK.new("1.1", "200", "OK").tap { |response| allow(response).to receive(:body).and_return(body) }
  end

  it "downloads the image, with the content type identified from its bytes" do
    respond_with(success(jpeg))

    image = described_class.new(url).download

    expect(image.content_type).to eq("image/jpeg")
    expect(image.io.read).to eq(jpeg)
    expect(Net::HTTP).to have_received(:start).with("lh3.googleusercontent.com", 443, hash_including(use_ssl: true, open_timeout: 5, read_timeout: 5))
  end

  it "never requests a URL outside Google's avatar host, or over plain HTTP" do
    allow(Net::HTTP).to receive(:start)

    [ "https://example.com/a/photo.jpg", "http://lh3.googleusercontent.com/a/photo.jpg",
      "https://googleusercontent.com.evil.test/a.jpg", "not a url", nil ].each do |unsafe|
      expect(described_class.new(unsafe).download).to be_nil
    end
    expect(Net::HTTP).not_to have_received(:start)
  end

  it "gives nothing back for a response that isn't a success" do
    respond_with(Net::HTTPNotFound.new("1.1", "404", "Not Found"))

    expect(described_class.new(url).download).to be_nil
  end

  it "refuses bytes that aren't an image, whatever the server claims" do
    respond_with(success(file_fixture("not_an_image.jpg").binread))

    expect(described_class.new(url).download).to be_nil
  end

  it "refuses an image larger than 2 MB" do
    respond_with(success(jpeg + ("0" * GoogleAvatar::MAX_SIZE)))

    expect(described_class.new(url).download).to be_nil
  end

  it "gives nothing back, without raising, when the network fails" do
    allow(Net::HTTP).to receive(:start).and_raise(Net::OpenTimeout)
    expect(described_class.new(url).download).to be_nil

    allow(Net::HTTP).to receive(:start).and_raise(SocketError)
    expect(described_class.new(url).download).to be_nil
  end
end
