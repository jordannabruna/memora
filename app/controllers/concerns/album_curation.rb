# Reports album_curated to PostHog the first time one of the person's albums is curated: its
# layout, order or adjustment changed, or a sticker stuck on it (Album#curated!). It is the signal
# that the product became an album rather than a pile of uploads — sent once per album, with the
# tool that did it first and never anything the person made with it.
module AlbumCuration
  extend ActiveSupport::Concern

  private

  # Marks the album as curated with the tool just used ("layout", "order", "adjustment" or
  # "sticker"), reporting it when this was the album's first curation.
  def report_curation(album, tool)
    Analytics.capture(Current.user, "album_curated", tool:) if album.curated!
  end
end
