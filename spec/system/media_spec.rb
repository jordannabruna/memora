require "rails_helper"

RSpec.describe "Media", type: :system do
  include ActiveJob::TestHelper

  let(:memory) { create(:memory, user: User.last) }
  let(:photo) { Rails.root.join("spec/fixtures/files/photo.jpg") }
  let(:another_photo) { Rails.root.join("spec/fixtures/files/photo.png") }

  before do
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: "108234567890123456789",
      info: { name: "Ana Souza", email: "ana@example.com", image: "https://lh3.googleusercontent.com/a/photo.jpg" }
    )

    visit root_path
    click_button "Fazer login com o Google"
    # A new account starts on the first-use tutorial (tutorial_spec.rb); these specs are past it.
    click_button "Pular"
    expect(page).to have_current_path(root_path)
  end

  after do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  it "adds photos from the gallery to an empty album, and they are still there on a later visit" do
    visit memory_path(memory)
    expect(page).to have_text("Seu álbum está esperando as fotos.")

    attach_file "media_files_gallery", [ photo, another_photo ], make_visible: true

    expect(page).to have_text("2 fotos adicionadas.")
    expect(page).to have_text(/fotos \(2\)/i)
    expect(page).to have_css("ul turbo-frame", count: 2)
    expect(page).not_to have_text("Seu álbum está esperando as fotos.")

    visit memory_path(memory)

    expect(page).to have_css("ul turbo-frame", count: 2)
    expect(page).to have_text("Escolher da galeria")
  end

  it "shows each new photo as being prepared and swaps in the image once it is ready" do
    visit memory_path(memory)

    attach_file "media_files_gallery", [ photo, another_photo ], make_visible: true

    expect(page).to have_text("Preparando foto…", count: 2)
    expect(page).to have_no_css("ul img")

    perform_enqueued_jobs(only: ActiveStorage::TransformJob)

    expect(page).to have_css("ul img", count: 2, wait: 10)
    expect(page).to have_no_text("Preparando foto…")
  end

  it "recovers a photo whose image failed to load, without the page being reloaded" do
    file = create(:media, album: memory.album).file.variant(:grid).processed.image.blob
    stored = file.download
    file.service.delete(file.key)

    visit memory_path(memory)

    # The image failed, and the tile is waiting to ask for itself again.
    expect(page).to have_css("ul turbo-frame[data-frame-refresh-attempts] img")
    expect(page.evaluate_script("document.querySelector('ul img').naturalWidth")).to eq(0)

    file.service.upload(file.key, StringIO.new(stored))

    expect(page).to have_no_css("turbo-frame[data-frame-refresh-attempts]", wait: 10)
    expect(page.evaluate_script("document.querySelector('ul img').naturalWidth")).to be > 0
  end

  it "adds a photo taken with the camera to an album that already has some" do
    create(:media, album: memory.album)

    on_a_touch_screen do
      visit memory_path(memory)

      expect(page).to have_css("label", text: "Tirar foto")
      attach_file "media_files_camera", photo, make_visible: true

      expect(page).to have_text("1 foto adicionada.")
      expect(page).to have_text(/fotos \(2\)/i)
    end
  end

  it "offers only the gallery on a computer, where capture would open the same file picker" do
    visit memory_path(memory)

    expect(page).to have_css("label", text: "Escolher da galeria")
    expect(page).to have_no_css("label", text: "Tirar foto")
  end

  it "keeps going when one file fails, and adds the ones that uploaded" do
    refuse_upload_of("photo.png")
    visit memory_path(memory)

    attach_file "media_files_gallery", [ photo, another_photo ], make_visible: true

    within("li", text: "photo.jpg") { expect(page).to have_text("Enviada") }
    within("li", text: "photo.png") do
      expect(page).to have_text("Não foi possível enviar.")
      expect(page).to have_button("Tentar de novo")
    end
    expect(page).to have_field("media_files_gallery", type: "file", disabled: true, visible: :all)

    click_button "Adicionar 1 foto"

    expect(page).to have_text("1 foto adicionada.")
    expect(page).to have_css("ul turbo-frame", count: 1)
    expect(memory.album.media.count).to eq(1)
  end

  it "sends a failed file again on its own and then adds the whole batch" do
    refusal = refuse_upload_of("photo.png")
    visit memory_path(memory)

    attach_file "media_files_gallery", [ photo, another_photo ], make_visible: true
    expect(page).to have_button("Tentar de novo")

    refusal[:active] = false
    click_button "Tentar de novo"

    expect(page).to have_text("2 fotos adicionadas.")
    expect(page).to have_css("ul turbo-frame", count: 2)
  end

  it "lets the person choose again when every file failed" do
    refuse_upload_of("photo.jpg")
    visit memory_path(memory)

    attach_file "media_files_gallery", photo, make_visible: true

    expect(page).to have_text("Não foi possível enviar.")
    expect(page).to have_no_button("Adicionar 1 foto")
    expect(page).to have_field("media_files_gallery", type: "file", disabled: false, visible: :all)
  end

  it "shows each file's progress and locks the buttons while uploads are on their way" do
    gate = hold_uploads
    visit memory_path(memory)

    attach_file "media_files_gallery", [ photo, another_photo ], make_visible: true

    within("li", text: "photo.jpg") { expect(page).to have_css("progress").and have_text("Enviando…") }
    within("li", text: "photo.png") { expect(page).to have_css("progress").and have_text("Enviando…") }
    expect(page).to have_field("media_files_gallery", type: "file", disabled: true, visible: :all)
    expect(page).to have_field("media_files_camera", type: "file", disabled: true, visible: :all)

    2.times { gate << :go }

    expect(page).to have_text("2 fotos adicionadas.")
  end

  it "offers to add the uploaded photos again when the request that adds them fails" do
    outage = { active: true }
    allow_any_instance_of(MediaController).to receive(:create).and_wrap_original do |original, *arguments|
      outage[:active] ? original.receiver.head(:bad_gateway) : original.call(*arguments)
    end
    visit memory_path(memory)

    attach_file "media_files_gallery", [ photo, another_photo ], make_visible: true

    expect(page).to have_text("não foi possível adicioná-las ao álbum")
    expect(memory.album.media.count).to eq(0)
    uploaded = ActiveStorage::Blob.pluck(:id)

    outage[:active] = false
    click_button "Adicionar 2 fotos"

    expect(page).to have_text("2 fotos adicionadas.")
    expect(memory.album.media.map { |photo| photo.file.blob.id }).to match_array(uploaded)
  end

  it "stops a file that isn't an image before any upload starts" do
    visit memory_path(memory)

    attach_file "media_files_gallery", Rails.root.join("Gemfile"), make_visible: true

    expect(page).to have_text("“Gemfile” não é uma imagem JPEG, PNG ou WebP.")
    expect(ActiveStorage::Blob.count).to eq(0)
  end

  it "stops plain text named like a photo before any upload starts, going by its bytes" do
    visit memory_path(memory)

    attach_file "media_files_gallery", file_fixture("plain_text.jpg"), make_visible: true

    expect(page).to have_text("“plain_text.jpg” não é uma imagem JPEG, PNG ou WebP.")
    expect(ActiveStorage::Blob.count).to eq(0)
  end

  it "stops an image over 15MB before any upload starts" do
    huge = Rails.root.join("tmp/huge-#{SecureRandom.hex(4)}.jpg")
    # A real JPEG's bytes, padded past the limit: the browser reads the start to tell it's an image.
    FileUtils.cp(file_fixture("photo.jpg"), huge)
    File.open(huge, "r+b") { |file| file.truncate(15.megabytes + 1) }
    visit memory_path(memory)

    attach_file "media_files_gallery", huge, make_visible: true

    expect(page).to have_text("tem mais de 15 MB.")
    expect(ActiveStorage::Blob.count).to eq(0)
  ensure
    FileUtils.rm_f(huge)
  end

  it "stops a PNG over 25 megapixels before any upload starts, whatever its name says" do
    disguised = Rails.root.join("tmp/print-#{SecureRandom.hex(4)}.jpg")
    FileUtils.cp(file_fixture("over_25_megapixels.png"), disguised)
    visit memory_path(memory)

    attach_file "media_files_gallery", [ photo, disguised ], make_visible: true

    expect(page).to have_text("tem mais de 25 megapixels, o máximo para PNG. Salve em JPEG para enviar.")
    expect(ActiveStorage::Blob.count).to eq(0)
  ensure
    FileUtils.rm_f(disguised)
  end

  it "stops a selection of more than 10 photos before any upload starts" do
    visit memory_path(memory)

    attach_file "media_files_gallery", Array.new(11) { photo }, make_visible: true

    expect(page).to have_text("Envie até 10 fotos por vez. Você escolheu 11.")
    expect(ActiveStorage::Blob.count).to eq(0)
  end

  it "tells analytics why a selection was refused, without the files' names" do
    visit memory_path(memory)
    # PostHog only loads in production; a stand-in records what would have been sent.
    page.execute_script("window.captured = []; window.posthog = { capture: (...args) => window.captured.push(args) }")

    attach_file "media_files_gallery", Array.new(11) { photo }, make_visible: true

    expect(page).to have_text("Envie até 10 fotos por vez.")
    expect(page.evaluate_script("window.captured")).to eq([ [ "upload_rejected", { "reason" => "too_many_files", "files" => 11 } ] ])
  end

  # Makes the app refuse to register one file for direct upload — to the browser, an upload that
  # failed. Answers 404 instead of raising a server error Capybara would re-raise in the example.
  # Returns a switch: set [:active] to false and the next attempt goes through.
  def refuse_upload_of(filename)
    refusal = { active: true }

    allow(ActiveStorage::Blob).to receive(:create_before_direct_upload!).and_wrap_original do |original, **attributes|
      raise ActiveRecord::RecordNotFound if refusal[:active] && attributes[:filename] == filename

      original.call(**attributes)
    end

    refusal
  end

  # Keeps every upload waiting at its first step until the example pushes to the returned queue,
  # once per file — the only way to look at the screen while tiny fixture files are in flight.
  def hold_uploads
    gate = Queue.new

    allow(ActiveStorage::Blob).to receive(:create_before_direct_upload!).and_wrap_original do |original, **attributes|
      gate.pop
      original.call(**attributes)
    end

    gate
  end
end
