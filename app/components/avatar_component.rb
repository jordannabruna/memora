# The person's picture: the app's own copy of their Google avatar or, while there is none (not
# copied yet, or the download failed), the first letter of their name on a warm tone. Always served
# from the app's storage, never from Google's URL. Decorative — wherever it appears, the name or a
# label next to it already says whose it is.
class AvatarComponent < ViewComponent::Base
  # size is the diameter in pixels.
  def initialize(user:, size:)
    @user = user
    @size = size
  end

  # The avatar's derivative, or nil when it isn't available.
  def image
    @user.avatar_thumbnail
  end

  # The fallback: the name's first letter, or nothing when there is no name either. The saved name,
  # not one being edited: the profile redrawn with a name it just refused (blank) keeps its letter.
  def initial
    @user.name_in_database.to_s.strip.first&.upcase
  end

  # The circle's size, inline since it varies per use.
  def style
    "width: #{@size}px; height: #{@size}px; font-size: #{(@size * 0.42).round}px"
  end
end
