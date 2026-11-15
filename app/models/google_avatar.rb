require "net/http"

# Downloads a person's avatar from the URL Google gave at sign-in, so the product can keep its own
# copy instead of depending on a remote link that changes when the photo does and disappears with
# the Google account. Only Google's avatar host is fetched, over HTTPS, with short timeouts and a
# size cap; the bytes must actually be a JPEG, PNG or WebP image, whatever the server claims.
#
# Any failure — a timeout, a 404, something that isn't an image — comes back as nil rather than an
# exception: an avatar is decoration, never a reason to break anything or fill Sentry with errors.
class GoogleAvatar
  # The host Google serves profile photos from (lh3.googleusercontent.com and its siblings).
  HOST = /\A[a-z0-9-]+\.googleusercontent\.com\z/
  MAX_SIZE = 2.megabytes
  TIMEOUT = 5.seconds

  # The network errors a download can run into, all treated as "no avatar this time".
  NETWORK_ERRORS = [
    Net::OpenTimeout, Net::ReadTimeout, Net::HTTPBadResponse, SocketError, SystemCallError,
    OpenSSL::SSL::SSLError, EOFError, IOError
  ].freeze

  # A downloaded image: its bytes and the content type identified from them.
  Image = Data.define(:io, :content_type)

  def initialize(url)
    @uri = URI.parse(url.to_s)
  rescue URI::InvalidURIError
    @uri = nil
  end

  # The avatar's image, or nil when it can't be had.
  def download
    return unless fetchable?

    response = fetch
    return unless response.is_a?(Net::HTTPSuccess)

    body = response.body.to_s
    return if body.empty? || body.bytesize > MAX_SIZE

    content_type = Marcel::MimeType.for(StringIO.new(body))
    Image.new(io: StringIO.new(body), content_type:) if Media::CONTENT_TYPES.include?(content_type)
  rescue *NETWORK_ERRORS
    nil
  end

  private

  # Only an HTTPS URL on Google's avatar host: the URL arrives with the sign-in, and nothing else
  # is worth a request from the server.
  def fetchable?
    @uri.is_a?(URI::HTTPS) && @uri.host.to_s.match?(HOST)
  end

  # The GET request itself.
  def fetch
    Net::HTTP.start(@uri.host, @uri.port, use_ssl: true, open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
      http.get(@uri.request_uri)
    end
  end
end
