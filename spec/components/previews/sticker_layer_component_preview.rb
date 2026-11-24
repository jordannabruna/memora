class StickerLayerComponentPreview < ViewComponent::Preview
  # A photo's stickers at all five slots, over stand-ins of the tiles a phone shows: the mosaic's
  # small and large tiles, a square of two columns and a wide strip photo. The sizes follow each
  # tile, within their floor and ceiling.
  def on_photos
    stickers = Media.new(id: 1, position: 1).stickers.tap do |photo_stickers|
      { "top_left" => "heart", "top_right" => "star", "center" => "sun", "bottom_left" => "flower", "bottom_right" => "leaf" }
        .each_with_index { |(position, key), index| photo_stickers.build(id: index + 1, catalog_key: key, position:) }
    end

    render_with_template(locals: { stickers: })
  end

  # The album's own stickers at the corners and center of a grid stand-in, the corners standing out
  # past its edge.
  def on_the_album
    album = Album.new(id: 1)
    { "top_left" => "cloud", "top_right" => "sparkles", "center" => "camera", "bottom_right" => "paper_plane" }
      .each_with_index { |(position, key), index| album.own_stickers.build(id: index + 1, catalog_key: key, position:) }

    render_with_template(locals: { stickers: album.own_stickers })
  end
end
