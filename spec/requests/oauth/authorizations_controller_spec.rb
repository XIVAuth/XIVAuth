require "rails_helper"

RSpec.describe "OAuth authorization code flow" do
  let(:user) { FactoryBot.create(:user) }
  let(:confidential) { true }
  let(:client) do
    FactoryBot.create(:oauth_client, grant_flows: ["authorization_code"], confidential: confidential,
                                     redirect_uris: [redirect_uri], scopes: ["user"])
  end

  def redirect_uri = "https://app.example/callback"

  def verifier = "v" * 64

  def params
    { client_id: client.client_id, redirect_uri: redirect_uri, response_type: "code", scope: "user" }
  end

  def pkce
    { code_challenge: Base64.urlsafe_encode64(Digest::SHA256.digest(verifier), padding: false),
      code_challenge_method: "S256" }
  end

  before { sign_in user }

  def authorize(extra = { })
    post oauth_authorization_path, params: params.merge(extra)
    Rack::Utils.parse_query(URI.parse(response.location.to_s).query)["code"]
  end

  def exchange(code, extra = { })
    post oauth_token_path, params: { grant_type: "authorization_code", code: code, redirect_uri: redirect_uri,
                                     client_id: client.client_id, client_secret: client.client_secret }.merge(extra)
    response.parsed_body
  end

  context "with a confidential client" do
    it "shows the consent screen without PKCE" do
      get oauth_authorization_path, params: params

      expect(response).to have_http_status(:ok)
    end

    it "exchanges a code without PKCE" do
      expect(exchange(authorize)).to include("access_token")
    end

    it "exchanges a code with PKCE" do
      expect(exchange(authorize(pkce), code_verifier: verifier)).to include("access_token")
    end

    it "requires the verifier for a code issued with PKCE" do
      expect(exchange(authorize(pkce))).to include("error" => "invalid_request")
    end
  end

  context "with a public client" do
    let(:confidential) { false }

    it "refuses an authorization request without PKCE" do
      get oauth_authorization_path, params: params

      expect(response).to have_http_status(:bad_request)
    end

    it "exchanges a code with PKCE" do
      expect(exchange(authorize(pkce), code_verifier: verifier)).to include("access_token")
    end
  end

  context "with an out-of-band redirect URI" do
    def redirect_uri = "urn:ietf:wg:oauth:2.0:oob"

    it "shows the code on a page, and the code can be exchanged" do
      post oauth_authorization_path, params: params
      follow_redirect!
      code = response.parsed_body.at_css("#authorization_code")["value"]

      expect(exchange(code)).to include("access_token")
    end

    it "shows a page when the user denies the request" do
      post oauth_authorization_path, params: params.merge(disposition: "deny")

      expect(response.body).to include("denied this application request")
    end

    it "does not issue a code when the user denies the request" do
      expect { authorize(disposition: "deny") }.not_to change(OAuth::AccessGrant, :count)
    end

    it "shows the error page for a denial with an unknown client" do
      post oauth_authorization_path, params: params.merge(disposition: "deny", client_id: "nope")

      expect(response.body).not_to include("denied this application request")
    end

    it "shows when the code expires" do
      post oauth_authorization_path, params: params
      follow_redirect!

      expect(response.body).to include("This code expires at")
    end

    it "does not show the expiry of another user's code" do
      post oauth_authorization_path, params: params
      code_page = response.location
      sign_in FactoryBot.create(:user)
      get code_page

      expect(response.body).not_to include("This code expires at")
    end
  end

  context "when the consent post is not authorizable" do
    it "responds with the error for an unknown scope" do
      authorize(scope: "nope")

      expect(response.location).to include("error=invalid_scope")
    end

    context "with a public client" do
      let(:confidential) { false }

      it "does not issue a code without PKCE" do
        expect { authorize }.not_to change(OAuth::AccessGrant, :count)
      end
    end
  end
end
