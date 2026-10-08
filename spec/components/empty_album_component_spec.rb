require "rails_helper"

RSpec.describe EmptyAlbumComponent, type: :component do
  it "invites the person to add photos instead of reporting something missing" do
    render_inline(described_class.new)

    expect(page).to have_text("Seu álbum está esperando as fotos.")
    expect(page).to have_text("Adicione quando quiser")
  end

  it "renders no call to action unless one is given" do
    render_inline(described_class.new)

    expect(page).not_to have_css("button")
  end

  it "renders the given call to action" do
    render_inline(described_class.new) do |component|
      component.with_action { "<button>Adicionar fotos</button>".html_safe }
    end

    expect(page).to have_button("Adicionar fotos")
  end
end
