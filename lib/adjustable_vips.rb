# image_processing's libvips builder with one operation of Memora's own: the album's adjustment of
# brightness, contrast and saturation, with its filter's tone (Album#adjustment).
# ShrinkOnLoadTransformer generates every variant through it, so an adjustment is just one more key
# in a variant's transformations — serializable into the variation key, which gives each set of
# values a variant record of its own and leaves the original file untouched.
#
# The operation runs in the vips pipeline that generates the derivative, never as a CSS filter: the
# file the browser downloads already carries the adjustment, and so does anything else made from it.
module AdjustableVips
  extend ImageProcessing::Chainable

  # The libvips processor plus #adjust. image_processing calls a method of the processor by the
  # name of the transformation's key, before falling back to a Vips::Image method of that name.
  class Processor < ImageProcessing::Vips::Processor
    # Coefficients of the saturation matrix in the Filter Effects spec (feColorMatrix "saturate",
    # which CSS saturate() is defined by): how much of each channel makes up a pixel's luminance.
    LUMINANCE = [ 0.213, 0.715, 0.072 ].freeze

    # The matrix of CSS sepia() at its full amount, from the Filter Effects spec: how much of each
    # channel makes up each channel of the toned pixel. The rows add up to more than 1 for red and
    # green, so the tone also warms and lifts the photo, as it does in the browser.
    SEPIA = [ [ 0.393, 0.769, 0.189 ], [ 0.349, 0.686, 0.168 ], [ 0.272, 0.534, 0.131 ] ].freeze

    # Applies brightness, contrast and saturation to the image, each a factor where 1 changes
    # nothing, after the filter's sepia tone, an amount where 0 is none and 1 the full tone. It is
    # the math of CSS's sepia(), brightness(), contrast() and saturate(), in that order and clamped
    # after each step as the spec does, so the album editor can preview an adjustment with those
    # CSS filters while the slider moves and land close to what this produces:
    #
    # - sepia tones the photo brown, as the album's sepia filter (Album#filter) asks
    # - brightness multiplies every channel (0.5 halves it)
    # - contrast stretches the channels away from mid-grey, or pulls them towards it
    # - saturation mixes each pixel with its own grey (0 is black and white, 2 twice as vivid)
    #
    # The tone comes first so the sliders work on the toned photo, as they do on any other: the
    # saturation then makes the sepia fainter or deeper instead of having nothing left to change.
    #
    # Meant to run after the resize — the first operation, so libvips decodes the original already
    # shrunk (ShrinkOnLoadTransformer) — so it only ever touches a derivative-sized image. The
    # image is brought to 8-bit sRGB first (a 16-bit PNG, a greyscale photo), and transparency is
    # kept as it was.
    def adjust(brightness:, contrast:, saturation:, sepia: 0)
      color = image.colourspace(:srgb)
      alpha = color.extract_band(3) if color.has_alpha?
      color = color.extract_band(0, n: 3) if alpha

      color = clamp(color.recomb(sepia_matrix(sepia))) unless sepia == 0
      color = clamp(color.linear(brightness, 0)) unless brightness == 1
      color = clamp(color.linear(contrast, 127.5 * (1 - contrast))) unless contrast == 1
      color = clamp(color.recomb(saturation_matrix(saturation))) unless saturation == 1

      alpha ? color.bandjoin(alpha) : color
    end

    private

    # Back to whole 8-bit values, rounded and cut at 0 and 255, as a browser does after each filter.
    def clamp(color)
      color.rint.cast(:uchar).copy(interpretation: :srgb)
    end

    # The 3×3 matrix of feColorMatrix "saturate": the pixel's luminance plus saturation times what
    # sets each channel apart from it. Every row adds up to 1, so a grey pixel stays the same grey.
    def saturation_matrix(saturation)
      ::Vips::Image.new_from_array(
        Array.new(3) do |row|
          LUMINANCE.each_with_index.map do |weight, column|
            weight * (1 - saturation) + (row == column ? saturation : 0)
          end
        end
      )
    end

    # The 3×3 matrix of CSS sepia(): the full tone's matrix for the amount asked, and the photo as
    # it was for the rest — at 1 it is the tone alone.
    def sepia_matrix(amount)
      ::Vips::Image.new_from_array(
        SEPIA.each_with_index.map do |weights, row|
          weights.each_with_index.map { |weight, column| weight * amount + (row == column ? 1 - amount : 0) }
        end
      )
    end
  end
end
