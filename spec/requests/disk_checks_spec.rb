require "rails_helper"

RSpec.describe "Disk checks", type: :request do
  it "redirects to the login screen when signed out" do
    get disk_check_path

    expect(response).to redirect_to(login_path)
  end

  it "reports the temporary directory's disk and the memory limit" do
    sign_in_via_google

    get disk_check_path

    body = response.parsed_body
    expect(body["tmpdir"]).to eq(Dir.tmpdir)
    expect(body.dig("disk", "total_bytes")).to be_positive
    expect(body.dig("disk", "available_bytes")).to be_positive
    expect(body).to have_key("memory_limit")
  end
end
