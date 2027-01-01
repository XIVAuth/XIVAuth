require "rails_helper"

RSpec.describe "OAuth client secret upgrade" do
  let(:secret) { "s" * 32 }
  let(:client) { FactoryBot.create(:oauth_client, client_secret: secret) }

  def request_token
    post oauth_token_path, params: { grant_type: "client_credentials", client_id: client.client_id,
                                     client_secret: secret }
  end

  it "accepts a plaintext stored secret and hashes it" do
    expect { request_token }.to change { client.reload.client_secret }.from(secret).to(start_with("$2"))
                                                                      .and change { response&.status }.to(200)
  end
end
