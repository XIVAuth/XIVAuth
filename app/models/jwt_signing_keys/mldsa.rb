class JwtSigningKeys::MLDSA < JwtSigningKey
  DEFAULT_PARAMETER = "ML-DSA-65".freeze

  after_initialize :generate_keypair, if: -> { new_record? && self[:private_key].blank? && self.class.supported? }
  validates :public_key, presence: true
  validates :parameter, inclusion: ::JWT::JWA::MlDsa::PARAMETERS.keys

  validate :validate_openssl_support
  validate :validate_public_key_consistent, if: :keys_changed?

  def self.supported?
    ::JWT::JWA::MlDsa.supported?
  rescue StandardError
    false
  end

  def usable?
    self.class.supported?
  end

  # @return [OpenSSL::PKey::PKey] An ML-DSA private key.
  def private_key
    @private_key ||= OpenSSL::PKey.read(self[:private_key])
  end

  # @param [OpenSSL::PKey::PKey] key The ML-DSA private key to store.
  def private_key=(key)
    self[:private_key] = key.private_to_pem
    self[:public_key] = key.public_to_pem

    @private_key = key
    @public_key = nil # needs to be recalculated from the PEM, can be deferred.

    detected = ::JWT::JWA::MlDsa.key_algorithm(key)
    key_params[:parameter] = detected if detected
  end

  # @return [OpenSSL::PKey::PKey] An ML-DSA public key.
  def public_key
    return @public_key if @public_key.present?

    if self[:public_key].present?
      @public_key = OpenSSL::PKey.read(self[:public_key])
    elsif self[:private_key].present?
      logger.warn "Public key not saved for ML-DSA key #{id}, deriving from private key."

      derived_key = OpenSSL::PKey.read(private_key.public_to_pem)
      self[:public_key] = derived_key.public_to_pem
      @public_key = derived_key
    end
  end

  def generate_keypair(parameter = nil)
    parameter ||= key_params[:parameter] || DEFAULT_PARAMETER
    self.private_key = OpenSSL::PKey.generate_key(parameter)
  end

  def parameter
    key_params[:parameter] || (public_key && ::JWT::JWA::MlDsa.key_algorithm(public_key))
  end

  def parameter=(parameter)
    return if self[:private_key].present?

    key_params[:parameter] = parameter
  end

  def supported_algorithms
    [parameter].compact
  end

  def self.preferred_key_for_algorithm(algorithm_name)
    return nil unless supported?

    active.where("key_params->>'parameter' = ?", algorithm_name).order(id: :desc).first
  end

  private def validate_openssl_support
    return if self.class.supported?

    errors.add(:base, "ML-DSA is not supported by this system's OpenSSL")
  end

  private def validate_public_key_consistent
    return unless self.class.supported?
    return if public_key.blank? || self[:private_key].blank?

    sig_data = "CRYPTO_VALIDATION_OPERATION"

    # Pure ML-DSA takes no digest.
    signature = private_key.sign(nil, sig_data)
    return if public_key.verify(nil, signature, sig_data)

    errors.add(:public_key, "must be consistent with the private key")
  rescue OpenSSL::PKey::PKeyError
    errors.add(:public_key, "must be consistent with the private key")
  end
end
