class OAuth::AuthorizationsController < Doorkeeper::AuthorizationsController
  include OAuth::BuildsPermissiblePolicies
  include OAuth::RecordsAuthorizeMetrics

  before_action :set_client_application

  # The out-of-band code page.
  def show
    grant = ::OAuth::AccessGrant.by_token(params[:code])
    @grant = grant if grant && grant.resource_owner == current_resource_owner
  end

  def new
    pre_auth.validate # need to validate first to populate info for preflight

    # Preflight checks
    @preflight = ::OAuth::PreflightCheck.new(pre_auth)

    unless @preflight.valid?
      render_preflight_error
      return
    end

    super
  end

  def create
    # Cheat to get around needing client-side JavaScript to submit a DELETE.
    # The actual DELETE method still works, so this is in addition to compliance, at least.
    return destroy if params["disposition"] == "deny"

    super

    # Quietly return if authorization has already failed.
    return if @authorize_response.nil?

    token = @authorize_response.auth.token
    if token.respond_to? :permissible_policy
      policy = build_permissible_policy
      if policy.rules.present?
        policy.save!

        token.permissible_policy = policy
        token.save!
      end
    end

    # log the successful auth to sentry.
    record_authorize_metric(
      oauth_client: @authorize_response.pre_auth.client.application,
      response_type: @authorize_response.pre_auth.response_type,

      # FIXME(DEPS): https://github.com/getsentry/sentry-ruby/issues/2842
      resource_owner_id: @authorize_response.issued_token.resource_owner_id
    )
  end

  # An out-of-band app cannot be told about a denial, so tell the user instead of showing them the error.
  def destroy
    return super unless Doorkeeper::OAuth::Helpers::URIChecker.oob_uri?(params[:redirect_uri])
    return if refuse_invalid_client?(pre_auth)

    render :denied
  end

  private def set_client_application
    return unless params[:client_id].present?

    oauth_client = ClientApplication::OAuthClient.find_by(uid: params[:client_id])
    @client_application = oauth_client&.application
  end

  private def render_preflight_error
    render :preflight_error, status: :bad_request
  end
end
