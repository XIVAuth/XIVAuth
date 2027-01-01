# Revert force_pkce to only apply to public clients.
module Doorkeeper::ConfidentialPkceExemption
  module PreAuthorization
    private def validate_code_challenge
      client.confidential || super
    end
  end

  module AuthorizationCodeRequest
    private def validate_params
      return super unless client&.confidential

      @missing_param =
        if grant&.uses_pkce? && code_verifier.blank?
          :code_verifier
        elsif redirect_uri.blank?
          :redirect_uri
        end

      @missing_param.nil?
    end
  end
end
