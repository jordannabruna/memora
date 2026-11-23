class PhotoReorderControlComponentPreview < ViewComponent::Preview
  # What a tap does on one photo of the album editor's grid: select it (nothing selected yet), let
  # it go (it is the selected one) or swap it with the selected one.
  # @param action select { choices: [select, release, swap] }
  def default(action: "select")
    memory = Memory.new(id: 1, title: "Viagem a Pirenópolis")
    photo, other = Array.new(2) { |index| memory.build_album.media.build(id: index + 1, position: index + 1) }
    selected = { "select" => nil, "release" => photo, "swap" => other }.fetch(action)

    render_with_template(locals: { memory:, photo:, selected: })
  end
end
