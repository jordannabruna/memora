# index.pdf of an export package: the collection as something a person reads, with no Memora and
# no extracting the .zip first — one file that opens on any phone or computer and can be printed. A
# cover with who it belongs to and what it holds, then every memory in the order it happened, with
# its texts and its photos in small, and under each photo where its original is inside the package.
# index.json (ExportIndex) is the same collection for a program to read; this one is for the person.
#
# The thumbnails are made here, from the originals, without the album's adjustment or stickers: the
# package carries the originals and not the rendered album (kickoff §5), and the index shows what
# the package has. One photo at a time — downloaded to a temporary file, shrunk on load, written
# as a small JPEG without metadata and removed right after — so the memory it takes is the PDF's
# own, never a whole original's. A photo that can't be shrunk (a damaged file) gets a placeholder
# in its place and a line in the log: one bad photo never costs the person the whole package.
#
# Built only inside the export's background job (ExportPackage), never in a request.
class ExportPdf
  # The cover's export date is the person's day, not UTC's: the app runs in UTC, and after 21h in
  # Brasília UTC is already on the next day.
  TIME_ZONE = "America/Sao_Paulo"

  # The thumbnail's longest side, in pixels: sharp at the grid's size, even printed, while hundreds
  # of photos still add up to a PDF of a few tens of megabytes.
  THUMBNAIL_SIZE = 600
  THUMBNAIL_QUALITY = 80

  COLUMNS = 3
  GUTTER = 12

  FONTS_PATH = Rails.root.join("vendor/fonts")

  # Memora's palette (docs/design/colors_and_type.css), as Prawn takes it: hex without the "#".
  COLORS = {
    cream: "FAF6EE",
    cream_dark: "F3ECD9",
    border: "E8DCC4",
    text: "1C1410",
    text_secondary: "6B5744",
    caption: "A8917A",
    brand: "C97B2E"
  }.freeze

  # user: whose package it is, for the cover. index: the package's ExportIndex, whose entries say
  # which memories it has, in order, and where each photo went.
  def initialize(user, index)
    @user = user
    @index = index
  end

  # The PDF's bytes.
  def render
    document.render
  end

  private

  attr_reader :pdf

  # The whole document: cover, one section per memory and the page numbers.
  def document
    @pdf = Prawn::Document.new(page_size: "A4", margin: [ 48, 48, 64, 48 ], compress: true,
      info: { Title: "Minhas memórias", Creator: "Memora" })
    register_fonts

    cover
    if @index.entries.any?
      pdf.start_new_page
      @index.entries.each_with_index { |entry, position| memory_section(entry, first: position.zero?) }
    end
    footer

    pdf
  end

  # The vendored TTFs, which cover the accents of Portuguese — Prawn's built-in fonts don't
  # cover UTF-8 beyond Latin-1, and the design's fonts are these anyway.
  def register_fonts
    pdf.font_families.update(
      "DM Sans" => { normal: FONTS_PATH.join("DMSans-Regular.ttf").to_s, bold: FONTS_PATH.join("DMSans-Medium.ttf").to_s },
      "Playfair Display" => { normal: FONTS_PATH.join("PlayfairDisplay-SemiBold.ttf").to_s }
    )
    pdf.font "DM Sans"
  end

  # The first page: whose collection it is, when it was exported and how much it holds, and how to
  # find the photos in the package.
  def cover
    pdf.canvas do
      pdf.fill_color COLORS[:cream]
      pdf.fill_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height
    end

    pdf.move_down 180
    pdf.font("Playfair Display") { pdf.text "Memora", size: 44, color: COLORS[:brand] }
    pdf.move_down 6
    pdf.text "Minhas memórias", size: 14, color: COLORS[:text_secondary]
    pdf.move_down 48

    pdf.font("Playfair Display") { pdf.text @user.name, size: 22, color: COLORS[:text] } if @user.name.present?
    pdf.move_down 8
    pdf.text "Exportado em #{I18n.l(Time.current.in_time_zone(TIME_ZONE).to_date, format: :long)}", size: 11, color: COLORS[:text_secondary]
    pdf.text summary, size: 11, color: COLORS[:text_secondary]

    pdf.move_down 48
    pdf.stroke_color COLORS[:border]
    pdf.stroke_horizontal_rule
    pdf.move_down 16
    pdf.text "Cada foto está no arquivo .zip, na pasta da sua memória. Abaixo de cada miniatura está o " \
      "caminho do arquivo original dentro do pacote. Os mesmos dados, para outros programas, estão em index.json.",
      size: 9, color: COLORS[:text_secondary], leading: 3
    pdf.move_down 8
    pdf.text ExportIndex::NOTE, size: 9, color: COLORS[:text_secondary], leading: 3
    pdf.move_down 8
    pdf.text "Nenhuma memória guardada ainda.", size: 9, color: COLORS[:caption] if @index.entries.empty?
  end

  # "12 memórias · 48 fotos".
  def summary
    helpers = ApplicationController.helpers
    [ helpers.pluralize(@index.entries.size, "memória", plural: "memórias"),
      helpers.pluralize(@index.photo_count, "foto", plural: "fotos") ].join(" · ")
  end

  # One memory: title, the line with date, place, category and favorite, the description and the
  # photos. A memory starts on a new page when too little of the current one is left for its
  # heading to sit with what follows it.
  def memory_section(entry, first:)
    memory = entry.memory

    unless first
      pdf.start_new_page if pdf.cursor < 160
      separator unless pdf.cursor > pdf.bounds.height - 1
    end

    pdf.font("Playfair Display") { pdf.text memory.title, size: 20, color: COLORS[:text], leading: 2 }
    pdf.move_down 6
    details(memory)

    if memory.description.present?
      pdf.move_down 12
      pdf.text memory.description, size: 10.5, color: COLORS[:text], leading: 4
    end

    pdf.move_down 16
    if entry.photos.any?
      photo_grid(entry.photos)
    else
      pdf.text "Memória sem fotos.", size: 9, color: COLORS[:caption]
      pdf.move_down 12
    end
  end

  # The thin line between two memories on the same page.
  def separator
    pdf.move_down 8
    pdf.stroke_color COLORS[:border]
    pdf.stroke_horizontal_rule
    pdf.move_down 24
  end

  # "12 de julho de 2026 · Pirenópolis, GO · Favorita", then the category as a pill in its colors.
  def details(memory)
    parts = [ I18n.l(memory.happened_on, format: :long), memory.location.presence, ("Favorita" if memory.favorite) ]
    pdf.text parts.compact.join("  ·  "), size: 9.5, color: COLORS[:caption]
    category_pill(memory.category) if memory.category
  end

  # The category's name on a rounded pill, in the tones the product paints it with.
  def category_pill(category)
    palette = Category::COLORS.fetch(category.color)
    size = 8.5
    padding = 6
    width = pdf.width_of(category.name, size:) + padding * 2
    height = size + 7

    pdf.move_down 6
    top = pdf.cursor
    pdf.fill_color palette[:pill].delete("#")
    pdf.fill_rounded_rectangle [ 0, top ], width, height, height / 2
    pdf.fill_color palette[:text].delete("#")
    pdf.font("DM Sans", style: :bold) do
      pdf.text_box category.name, at: [ padding, top - 3.5 ], width: width, height: height, size:
    end
    pdf.move_cursor_to top - height
  end

  # The memory's photos in rows of COLUMNS, each thumbnail with its path in the package under it. A
  # row never splits across pages: one that doesn't fit goes whole to the next.
  def photo_grid(photos)
    cell = (pdf.bounds.width - GUTTER * (COLUMNS - 1)) / COLUMNS

    photos.each_slice(COLUMNS) do |row|
      caption_height = row.map { |photo| pdf.height_of(photo.path, width: cell, size: 7) }.max
      row_height = cell + 5 + caption_height
      pdf.start_new_page if pdf.cursor < row_height

      top = pdf.cursor
      row.each_with_index do |photo, column|
        pdf.bounding_box([ column * (cell + GUTTER), top ], width: cell, height: row_height) do
          pdf.bounding_box([ 0, row_height ], width: cell, height: cell) { thumbnail(photo.blob, cell) }
          pdf.move_down 5
          pdf.text photo.path, size: 7, color: COLORS[:text_secondary]
        end
      end
      pdf.move_cursor_to [ top - row_height - GUTTER, 0 ].max
    end
  end

  # The photo in small, centered on a square of the cream tone; or, if it can't be made, the square
  # with a note in its place.
  def thumbnail(blob, size)
    pdf.fill_color COLORS[:cream_dark]
    pdf.fill_rectangle [ 0, size ], size, size

    with_thumbnail_file(blob) { |path| pdf.image path, fit: [ size, size ], position: :center, vposition: :center }
  rescue StandardError => error
    Rails.logger.warn("[ExportPdf] thumbnail for blob #{blob.id} failed, placeholder used: #{error.class}: #{error.message}")
    pdf.fill_color COLORS[:caption]
    pdf.text_box "Miniatura indisponível", at: [ 0, size ], width: size, height: size, size: 8,
      align: :center, valign: :center
  end

  # Yields the path of the photo's thumbnail: a JPEG of at most THUMBNAIL_SIZE on its longest side,
  # upright as the camera recorded it and without metadata (the original's EXIF carries where it was
  # taken). The original is downloaded to a temporary file and, with no loader option, the resize
  # goes through vips' thumbnail, which decodes a JPEG or WebP already shrunk — the same approach as
  # the product's derivatives (ShrinkOnLoadTransformer). Both files are removed when the block ends.
  def with_thumbnail_file(blob)
    blob.open do |original|
      Tempfile.create([ "memora-thumbnail", ".jpg" ]) do |thumbnail|
        ImageProcessing::Vips.source(original.path)
          .resize_to_limit(THUMBNAIL_SIZE, THUMBNAIL_SIZE)
          .custom { |image| flatten(image.colourspace(:srgb)) }
          .convert("jpg")
          .saver(quality: THUMBNAIL_QUALITY, strip: true)
          .call(destination: thumbnail.path)
        yield thumbnail.path
      end
    end
  end

  # A JPEG has no transparency: a PNG's is laid over white, as the page under it.
  def flatten(image)
    image.has_alpha? ? image.flatten(background: [ 255, 255, 255 ]) : image
  end

  # "Memora · Minhas memórias" and "página 2 de 9" at the foot of every page but the cover.
  def footer
    pdf.fill_color COLORS[:caption]
    options = { at: [ 0, -24 ], width: pdf.bounds.width, size: 8, color: COLORS[:caption], page_filter: ->(page) { page > 1 }, start_count_at: 2 }
    pdf.number_pages "Memora · Minhas memórias", options.merge(align: :left)
    pdf.number_pages "página <page> de <total>", options.merge(align: :right)
  end
end
