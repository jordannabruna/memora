# Builds the export's .zip: everything the person uploaded, in the quality they uploaded it, one
# folder per memory. Originals only — derivatives are the product's convenience, not the person's
# data. Each photo is streamed from the storage service into the zip in chunks, one at a time, so
# memory stays flat however large the collection is. At the root go index.json (ExportIndex), for
# programs, and index.pdf (ExportPdf), for the person: what turns a pile of files back into
# memories — titles, dates, places, texts.
#
# It only knows where to write. Today that's a temporary file on local disk (Export#generate!);
# streaming straight to the storage service, for collections too large for the instance's disk,
# would change only this destination (decision recorded in sc-276).
class ExportPackage
  # Characters no common file system accepts in a name.
  UNSAFE_CHARACTERS = /[\/\\:*?"<>|\x00-\x1f]/
  NAME_MAX_LENGTH = 80

  def initialize(user)
    @user = user
  end

  # Writes the zip to path. Yields how many memories are in the package so far after each one, so
  # the caller can report progress.
  def write(path)
    used_folders = Set.new
    entries = []

    Zip::OutputStream.open(path) do |zip|
      memories.each.with_index(1) do |memory, done|
        folder = unique_name(folder_name(memory), used_folders)
        entries << ExportIndex::Entry.new(memory:, photos: write_memory(zip, folder, memory.album.media))
        yield done if block_given?
      end

      write_index(zip, ExportIndex.new(entries))
    end
  end

  private

  # The person's memories in the order they happened, with each photo's file and the category the
  # index names at hand.
  def memories
    @user.memories.order(:happened_on, :id).includes(:category, album: { media: { file_attachment: :blob } })
  end

  # One memory's folder: its photos, numbered in album order, or the folder alone when it has none,
  # so a memory without photos is still in the package. Returns where each photo went, for the index.
  def write_memory(zip, folder, photos)
    zip.put_next_entry("#{folder}/") if photos.empty?

    digits = photos.size.to_s.size
    photos.map.with_index(1) do |photo, number|
      path = "#{folder}/#{photo_name(photo, number, digits)}"
      # Stored, not compressed: photos are already compressed, and the free instance's CPU is
      # better spent elsewhere.
      zip.put_next_entry(path, nil, nil, Zip::Entry::STORED)
      photo.file.download { |chunk| zip.write(chunk) }
      ExportIndex::Photo.new(path:, blob: photo.file.blob)
    end
  end

  # The two indexes at the root of the package. Compressed, unlike the photos: the JSON is text,
  # which shrinks well.
  def write_index(zip, index)
    zip.put_next_entry("index.json")
    zip.write(index.to_json)
    zip.put_next_entry("index.pdf")
    zip.write(ExportPdf.new(@user, index).render)
  end

  # "2026-07-12 Viagem a Pirenópolis": the date first, so the folders sort as the memories happened.
  def folder_name(memory)
    "#{memory.happened_on.iso8601} #{safe(memory.title)}".strip
  end

  # "01 IMG_1234.jpg": the album position first, then the name the file was uploaded with.
  def photo_name(photo, number, digits)
    "#{number.to_s.rjust(digits, "0")} #{safe(photo.file.filename.to_s)}"
  end

  # The name with characters file systems refuse taken out, squished and cut to a sane length.
  def safe(name)
    name.gsub(UNSAFE_CHARACTERS, " ").squish.truncate(NAME_MAX_LENGTH, omission: "")
  end

  # The name, or the name with " (2)", " (3)"… when another memory's folder already has it.
  def unique_name(name, used)
    candidate = name
    copy = 1
    candidate = "#{name} (#{copy += 1})" while used.include?(candidate)
    used << candidate
    candidate
  end
end
