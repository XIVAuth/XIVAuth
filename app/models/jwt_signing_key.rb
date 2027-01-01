class JwtSigningKey < ApplicationRecord
  encrypts :private_key

  validates :name, presence: true
  validates :type, presence: true

  validates :private_key, presence: true

  scope :active, -> { where(enabled: true).where("expires_at IS NULL or expires_at >= ?", Time.current) }

  attr_readonly :public_key, :raw_public_key, :raw_private_key, :jwk

  def to_param
    name
  end

  def raw_public_key
    self[:public_key]
  end

  def raw_private_key
    self[:private_key]
  end

  def jwk
    JWT::JWK.new(private_key, use: "sig", kid: name, **extra_jwk_fields)
  end

  def supported_algorithms
    raise NoMethodError, "Must be implemented by subclass"
  end

  # Whether this key can be loaded and used on this system. Subclasses that
  # depend on optional crypto support override this.
  def usable?
    true
  end

  def expired?
    expires_at.present? && expires_at <= Time.current
  end

  def active?
    enabled? && !expired?
  end

  def self.jwks
    jwk_set = active.select(&:usable?).map(&:jwk)

    JWT::JWK::Set.new(jwk_set)
  end

  # Maps an algorithm name to the spelling that active keys use. Case and "-", "_" or space separators are
  # ignored ("eddsa" becomes "EdDSA", "mldsa65" becomes "ML-DSA-65"). Unknown names come back unchanged, so the
  # normal validation rejects them.
  def self.canonical_algorithm(name)
    return name unless name.is_a?(String)

    known = active.flat_map(&:supported_algorithms).uniq
    known.find { |alg| alg.casecmp?(name) } ||
      known.find { |alg| loose_algorithm_name(alg) == loose_algorithm_name(name) } ||
      name
  end

  def self.loose_algorithm_name(name)
    name.downcase.delete("-_ ")
  end
  private_class_method :loose_algorithm_name

  def self.preferred_key_for_algorithm(algorithm_name)
    alg_type = JWT::JWA.find(algorithm_name).class
    case alg_type.to_s
    when "JWT::JWA::Rsa", "JWT::JWA::Ps"
      JwtSigningKeys::RSA.active.order(id: :desc).first
    when "JWT::EdDSA::Algo"
      JwtSigningKeys::Ed25519.active.order(id: :desc).first
    when "JWT::JWA::Hmac", "JWT::JWA::HmacRbNaCl"
      JwtSigningKeys::HMAC.active.order(id: :desc).first
    when "JWT::JWA::Ecdsa"
      JwtSigningKeys::ECDSA.preferred_key_for_algorithm(algorithm_name)
    when "JWT::JWA::MlDsa"
      JwtSigningKeys::MLDSA.preferred_key_for_algorithm(algorithm_name)
    end
  end

  def self.default_algorithm
    if DateTime.now > Time.new(2027, 02, 01, 00, 00, 00)
      "ML-DSA-65"
    else
      "EdDSA"
    end
  end

  private def extra_jwk_fields
    fields = {
      algs: supported_algorithms
    }

    fields[:exp] = expires_at.to_i if expires_at.present?

    fields
  end

  private def keys_changed?
    will_save_change_to_private_key? || will_save_change_to_public_key?
  end
end
