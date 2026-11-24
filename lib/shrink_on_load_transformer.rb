# Generates Active Storage variants with libvips' shrink-on-load, so a resize never decodes the
# whole original first.
#
# Rails' own vips transformer always passes a loader option (page: 0), and any loader option makes
# image_processing load the full image before resizing. For a 200MP phone photo (9180×16320) that
# is ~450MB of pixels for a 1200px variant: more than Render's 512MB instance can hold next to the
# app, so the job never finished and, with one worker thread, blocked every job queued after it.
# Without the loader option the first resize goes through Vips::Image.thumbnail, which decodes a
# JPEG or WebP already scaled down (measured: 528MB → 75MB peak for that photo). page: 0 is vips'
# default anyway, so dropping it changes nothing else; EXIF orientation is still applied, by the
# thumbnail operation instead of at load.
#
# The pipeline is AdjustableVips, libvips' plus the album's adjustment, which a variant asks for
# after its resize — so shrink-on-load still comes first.
class ShrinkOnLoadTransformer < ActiveStorage::Transformers::Vips
  # libvips' image_processing builder, with the album's adjustment as one more operation.
  def processor
    AdjustableVips
  end

  private

  # Same pipeline as Rails', minus the loader option that disables shrink-on-load.
  def process(file, format:)
    processor.source(file).convert(format).apply(operations).call
  end
end
