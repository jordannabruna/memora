require "rails_helper"

RSpec.describe PhotoUploadComponent, type: :component do
  let(:memory) { create(:memory) }

  before { render_inline(described_class.new(memory:)) }

  it "offers the gallery, for several photos at once, and the camera" do
    expect(page).to have_css("label", text: "Escolher da galeria")
    expect(page).to have_css("input#media_files_gallery[type=file][multiple]", visible: :all)
    expect(page).to have_css("label", text: "Tirar foto")
    expect(page).to have_css("input#media_files_camera[type=file][capture=environment]", visible: :all)
  end

  it "shows the camera only where the pointer is a finger, since a computer ignores capture" do
    expect(page).to have_css("label.hidden.pointer-coarse\\:flex", text: "Tirar foto")
    expect(page).to have_css("label.flex.flex-1:not(.hidden)", text: "Escolher da galeria")
  end

  it "accepts only the image types the server accepts, uploaded straight to the storage service" do
    page.all("input[type=file]", visible: :all).each do |input|
      expect(input[:accept]).to eq("image/jpeg,image/png,image/webp")
      expect(input["data-direct-upload-url"]).to be_present
    end
  end

  it "hands the server's limits to the browser" do
    form = page.find("form")

    expect(form[:action]).to eq("/memories/#{memory.id}/media")
    expect(form["data-photo-upload-max-files-value"]).to eq("10")
    expect(form["data-photo-upload-max-file-size-value"]).to eq(15.megabytes.to_s)
    expect(form["data-photo-upload-max-png-pixels-value"]).to eq("25000000")
  end

  it "carries the row each file gets while uploading, with a way to try a failed one again" do
    row = Capybara.string(rendered_content[%r{<template[^>]*>(.*)</template>}m, 1])

    expect(row).to have_css("li progress[max='100']")
    expect(row).to have_button("Tentar de novo", visible: :all)
  end

  it "keeps the button for a partly failed batch hidden until it is needed" do
    expect(page).to have_css("button[hidden]", text: "Adicionar fotos", visible: :all)
  end
end
