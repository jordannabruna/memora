require "rails_helper"

RSpec.describe PhotoReorderComponent, type: :component do
  let(:memory) { create(:memory) }
  let!(:photos) { Array.new(3) { create(:media, album: memory.album) } }

  it "shows the photos in the album's layout, each one tapped to be selected" do
    memory.album.update!(layout: :highlight_mosaic)

    render_inline(described_class.new(memory: memory.reload))

    expect(page).to have_text("Toque em uma foto para mudar a ordem.")
    expect(page).to have_css("[data-layout=highlight_mosaic] li", count: 3)
    expect(page).to have_css("li a[href*='selected=']", count: 3)
    expect(page).to have_no_css("section")
  end

  it "switches the whole screen to selection mode while a photo is selected" do
    render_inline(described_class.new(memory:, selected: photos[1]))

    expect(page).to have_css(".relative.z-20 ul li", count: 3)
    expect(page).to have_css("a.fixed.inset-0[aria-hidden=true][href='/memories/#{memory.id}/album/edit']", visible: :all)
    within("section[aria-labelledby=reorder-panel-heading]") do
      expect(page).to have_css("h3", text: "Foto 2 selecionada")
      expect(page).to have_text("Toque em outra foto para trocar de lugar.")
      expect(page).to have_link("Cancelar", href: "/memories/#{memory.id}/album/edit")
      expect(page).to have_button("Mover para o início", disabled: false)
      expect(page).to have_button("Mover para o fim", disabled: false)
      expect(page).to have_field("to", with: "start", type: :hidden)
      expect(page).to have_field("to", with: "end", type: :hidden)
    end
    expect(page).to have_css("button", text: "Trocar de lugar com a foto", count: 2)
  end

  it "disables the move to the end the photo already is at" do
    render_inline(described_class.new(memory:, selected: photos.first))
    expect(page).to have_button("Mover para o início", disabled: true)
    expect(page).to have_button("Mover para o fim", disabled: false)

    render_inline(described_class.new(memory:, selected: photos.last))
    expect(page).to have_button("Mover para o início", disabled: false)
    expect(page).to have_button("Mover para o fim", disabled: true)
  end

  it "offers no reordering for a lone photo, selected or not" do
    lone = create(:memory)
    photo = create(:media, album: lone.album)

    render_inline(described_class.new(memory: lone, selected: photo))

    expect(page).to have_css("ul li", count: 1)
    expect(page).to have_no_text("Toque em uma foto")
    expect(page).to have_no_css("li a, li form, section")
  end
end
