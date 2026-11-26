# The structured index of an export package, index.json: the data to import elsewhere someday,
# migrate to another service or read with a script — what the LGPD's portability asks for. Without
# an index the package is a pile of images; with it, every file is back with its title, date, place
# and story. The same collection for the person to read is index.pdf (ExportPdf), built from the
# same entries.
#
# Photos are referenced by their path inside the package, so the index works offline and after the
# folder is moved — a link to Memora would defeat the purpose of exporting. A memory without photos
# is in the index all the same: it's a valid record, and leaving it out would lose something the
# person wrote.
class ExportIndex
  # A memory and where its photos went in the package.
  Entry = Data.define(:memory, :photos)

  # One photo: its path in the package and the blob it came from.
  Photo = Data.define(:path, :blob)

  # Bumped if the JSON's shape ever changes in a way a reader would need to know about.
  VERSION = 1

  # Said in both indexes, index.json and index.pdf: someone who exports and finds the photo without
  # the filter they had set shouldn't think something broke. The package carries the originals
  # (kickoff §5).
  NOTE = "As fotos são os arquivos originais, como foram enviados. Os ajustes do álbum (brilho, " \
    "contraste, saturação e filtro), o layout e os adesivos aplicados no Memora não estão nas imagens.".freeze

  attr_reader :entries

  # entries: one per memory, in the order they appear in the package.
  def initialize(entries)
    @entries = entries
  end

  # index.json's contents.
  def to_json(*)
    JSON.pretty_generate(
      format: "memora-export",
      version: VERSION,
      generated_at: Time.current.iso8601,
      note: NOTE,
      memories: entries.map { |entry| memory_data(entry) }
    )
  end

  # How many photos the package has, for index.pdf's cover.
  def photo_count
    entries.sum { |entry| entry.photos.size }
  end

  private

  # One memory in index.json. Only what the person wrote and uploaded: no ids or timestamps of
  # Memora's own, which mean nothing outside it.
  def memory_data(entry)
    memory = entry.memory

    {
      title: memory.title,
      description: memory.description,
      happened_on: memory.happened_on.iso8601,
      location: memory.location,
      category: memory.category && { name: memory.category.name, color: memory.category.color },
      favorite: memory.favorite,
      photos: entry.photos.map { |photo| photo_data(photo) }
    }
  end

  # One photo in index.json: where it is in the package and what it was when uploaded.
  def photo_data(photo)
    {
      path: photo.path,
      original_filename: photo.blob.filename.to_s,
      content_type: photo.blob.content_type,
      byte_size: photo.blob.byte_size
    }
  end
end
