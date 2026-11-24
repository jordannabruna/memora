# The app's sticker catalog (StickerCatalog): every image with its label and key — where the
# drawings themselves can be reviewed. Stuck on photos, they are StickerLayerComponent's.
class StickerCatalogPreview < ViewComponent::Preview
  # Every sticker, each over a light and a dark backdrop: a sticker sits on photos of any tone.
  def catalog
    render_with_template(locals: { entries: StickerCatalog.entries })
  end
end
