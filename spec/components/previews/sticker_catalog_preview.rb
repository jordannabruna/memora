# The app's sticker catalog (StickerCatalog): every image with its label and key. There is no
# sticker component yet — this is where the drawings themselves can be reviewed.
class StickerCatalogPreview < ViewComponent::Preview
  # Every sticker, each over a light and a dark backdrop: a sticker sits on photos of any tone.
  def catalog
    render_with_template(locals: { entries: StickerCatalog.entries })
  end
end
