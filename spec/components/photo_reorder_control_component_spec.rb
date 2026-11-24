require "rails_helper"

RSpec.describe PhotoReorderControlComponent, type: :component do
  let(:memory) { create(:memory) }
  let!(:first) { create(:media, album: memory.album) }
  let!(:second) { create(:media, album: memory.album) }

  it "selects the photo with a tap while none is selected" do
    render_inline(described_class.new(memory:, photo: second))

    link = page.find("a[href='/memories/#{memory.id}/album/edit?selected=#{second.id}']")
    expect(link).to have_text("Mover a foto 2")
    expect(link["data-turbo-action"]).to eq("replace")
    expect(page).to have_no_css("form")
  end

  it "marks the selected photo, and lets it go with another tap" do
    render_inline(described_class.new(memory:, photo: second, selected: second))

    link = page.find("a[href='/memories/#{memory.id}/album/edit'][aria-current=true]")
    expect(link).to have_text("Foto 2 selecionada. Toque de novo para desmarcar")
    expect(link["data-turbo-action"]).to eq("replace")
  end

  it "swaps any other photo with the selected one" do
    render_inline(described_class.new(memory:, photo: first, selected: second))

    form = page.find("form[action='/memories/#{memory.id}/media/#{second.id}/position'][data-turbo-action=replace]")
    expect(form).to have_field("_method", with: "patch", type: :hidden)
    expect(form).to have_field("swap_with", with: first.id.to_s, type: :hidden)
    expect(form).to have_button("Trocar de lugar com a foto 1")
  end
end
