class ActionLink < ApplicationRecord
  LOOKUP_PREFIX = "action-link".freeze
  ENCRYPTION_SALT = "action-link-token".freeze
  THROTTLE_WINDOW = 5.minutes
  MAX_ACCESS_ATTEMPTS_PER_WINDOW = 12

  before_validation :ensure_token, on: :create

  enum :status, {
    pending: "pending",
    viewed: "viewed",
    completed: "completed",
    expired: "expired",
    revoked: "revoked"
  }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :subject, polymorphic: true, optional: true
  belongs_to :revoked_by, class_name: "User", optional: true

  has_many :access_logs, class_name: "ActionLinkAccessLog", dependent: :destroy

  validates :delivery_token, :lookup_token_digest, :action_type, presence: true
  validates :lookup_token_digest, uniqueness: true

  scope :recent_first, -> { order(updated_at: :desc, created_at: :desc) }

  def self.lookup(token)
    return if token.blank?

    find_by(lookup_token_digest: digest_for(token))
  end

  def self.lookup!(token)
    lookup(token) || raise(ActiveRecord::RecordNotFound)
  end

  def self.digest_for(token)
    Digest::SHA256.hexdigest("#{LOOKUP_PREFIX}:#{token}")
  end

  def token
    self.class.decrypt_token(delivery_token)
  end

  def token=(value)
    self.delivery_token = value.present? ? self.class.encrypt_token(value) : nil
    self.lookup_token_digest = self.class.digest_for(value) if value.present?
  end

  def past_expiry?
    expires_at.present? && expires_at.past?
  end

  def expire_if_needed!
    return unless pending? || viewed?
    return unless past_expiry?

    update_columns(status: "expired", updated_at: Time.current)
  end

  def available_for_completion?
    !completed? && !revoked? && !past_expiry?
  end

  def available_for_delivery?
    !completed? && !revoked?
  end

  def mark_viewed!(ip_address:, user_agent:)
    now = Time.current
    attributes = {
      last_accessed_at: now,
      access_count: access_count.to_i + 1,
      updated_at: now
    }

    if viewed_at.blank?
      attributes[:status] = "viewed" if pending?
      attributes[:viewed_at] = now
      attributes[:viewed_by_ip] = ip_address
      attributes[:viewed_user_agent] = user_agent
    end

    update_columns(attributes)
  end

  def resend!
    update!(last_sent_at: Time.current)
  end

  def revoke!(actor:)
    update!(
      status: :revoked,
      revoked_at: Time.current,
      revoked_by: actor,
      expires_at: [ expires_at, Time.current ].compact.min
    )
  end

  def rotate!
    raw_token = self.class.generate_token

    update!(
      delivery_token: raw_token,
      lookup_token_digest: self.class.digest_for(raw_token),
      status: :pending,
      last_accessed_at: nil,
      viewed_at: nil,
      viewed_by_ip: nil,
      viewed_user_agent: nil,
      revoked_at: nil,
      revoked_by: nil,
      last_sent_at: Time.current,
      access_count: 0
    )

    raw_token
  end

  def throttled_for?(ip_address)
    access_logs.recent_for(ip_address, window: THROTTLE_WINDOW).count >= MAX_ACCESS_ATTEMPTS_PER_WINDOW
  end

  def inventory_state
    return "revoked" if revoked?
    return "completed" if completed?
    return "expired" if expired? || past_expiry?
    return "viewed" if viewed? || viewed_at.present?

    "active"
  end

  private

  def ensure_token
    self.token = self.class.generate_token if delivery_token.blank?
  end

  def self.generate_token
    SecureRandom.base58(28)
  end

  def self.encrypt_token(value)
    token_encryptor.encrypt_and_sign(value)
  end

  def self.decrypt_token(value)
    return if value.blank?

    token_encryptor.decrypt_and_verify(value)
  rescue ActiveSupport::MessageEncryptor::InvalidMessage
    value
  end

  def self.token_encryptor
    secret = Rails.application.secret_key_base
    key = ActiveSupport::KeyGenerator.new(secret).generate_key(ENCRYPTION_SALT, ActiveSupport::MessageEncryptor.key_len)
    ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm")
  end
end
