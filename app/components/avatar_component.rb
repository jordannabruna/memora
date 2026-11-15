# The person's picture: the avatar that came from Google or, without one, the first letter of their
# name on a warm tone. Decorative — wherever it appears, the name or a label next to it already
# says whose it is. For now the image is Google's own URL; sc-271 copies it into the app's storage.
class AvatarComponent < ViewComponent::Base
  # size is the diameter in pixels.
  def initialize(user:, size:)
    @user = user
    @size = size
  end

  # Google's avatar URL, or nil when there is none.
  def image_url
    @user.avatar_url.presence
  end

  # The fallback: the name's first letter, or nothing when there is no name either.
  def initial
    @user.name.to_s.strip.first&.upcase
  end

  # The circle's size, inline since it varies per use.
  def style
    "width: #{@size}px; height: #{@size}px; font-size: #{(@size * 0.42).round}px"
  end
end
