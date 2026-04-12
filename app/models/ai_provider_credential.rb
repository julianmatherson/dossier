class AiProviderCredential < ApplicationRecord
  ENCRYPTION_SALT = "ai-provider-credential".freeze

  attr_accessor :required_enabled, :required_provider_key, :clear_api_key

  belongs_to :workspace

  validates :workspace_id, uniqueness: true
  validate :provider_access_is_configured
  validate :local_endpoint_must_be_http, if: -> { local_endpoint.present? }

  before_validation :apply_api_key_clear_request
  before_validation :normalize_local_endpoint

  def api_key
    return if api_key_ciphertext.blank?

    self.class.secret_encryptor.decrypt_and_verify(api_key_ciphertext)
  rescue ActiveSupport::MessageEncryptor::InvalidMessage
    nil
  end

  def api_key=(value)
    normalized = value.to_s.strip
    self.api_key_ciphertext = normalized.present? ? self.class.secret_encryptor.encrypt_and_sign(normalized) : nil
    self.api_key_last4 = normalized.present? ? normalized.last(4) : nil
  end

  def api_key_configured?
    api_key_ciphertext.present?
  end

  def local_endpoint_configured?
    local_endpoint.present?
  end

  def provider_ready?(provider_key)
    case provider_key.to_s
    when "openai"
      api_key_configured?
    when "local_openai"
      local_endpoint_configured?
    else
      true
    end
  end

  def self.secret_encryptor
    secret = Rails.application.secret_key_base
    key = ActiveSupport::KeyGenerator.new(secret).generate_key(ENCRYPTION_SALT, ActiveSupport::MessageEncryptor.key_len)
    ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm")
  end

  private

  def apply_api_key_clear_request
    self.api_key = nil if ActiveModel::Type::Boolean.new.cast(clear_api_key)
  end

  def normalize_local_endpoint
    self.local_endpoint = local_endpoint.to_s.strip.presence
  end

  def provider_access_is_configured
    return unless ActiveModel::Type::Boolean.new.cast(required_enabled)

    case required_provider_key.to_s
    when "openai"
      errors.add(:api_key, "is required for the selected provider") unless api_key_configured?
    when "local_openai"
      errors.add(:local_endpoint, "is required for local AI") unless local_endpoint_configured?
    end
  end

  def local_endpoint_must_be_http
    uri = URI.parse(local_endpoint)
    return if uri.is_a?(URI::HTTP) && uri.host.present?

    errors.add(:local_endpoint, "must be a valid http or https URL")
  rescue URI::InvalidURIError
    errors.add(:local_endpoint, "must be a valid http or https URL")
  end
end
