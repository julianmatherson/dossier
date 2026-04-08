class UserSession < ApplicationRecord
  DIGEST_PREFIX = "user-session".freeze

  belongs_to :user
  belongs_to :revoked_by, class_name: "User", optional: true

  validates :session_token_digest, presence: true, uniqueness: true
  validates :signed_in_at, :last_seen_at, presence: true

  scope :recent_first, -> { order(last_seen_at: :desc, created_at: :desc) }

  def self.issue_for(user:, ip_address:, user_agent:, mfa_verified_at: nil)
    raw_token = SecureRandom.base58(32)
    timestamp = Time.current

    record = user.user_sessions.create!(
      session_token_digest: digest_for(raw_token),
      signed_in_at: timestamp,
      last_seen_at: timestamp,
      ip_address: ip_address,
      user_agent: user_agent,
      mfa_verified_at: mfa_verified_at
    )

    [ raw_token, record ]
  end

  def self.lookup(user, raw_token)
    return if user.blank? || raw_token.blank?

    user.user_sessions.find_by(session_token_digest: digest_for(raw_token))
  end

  def self.digest_for(raw_token)
    Digest::SHA256.hexdigest("#{DIGEST_PREFIX}:#{raw_token}")
  end

  def active?
    signed_out_at.blank? && revoked_at.blank?
  end

  def revoke!(actor:)
    update!(revoked_at: Time.current, revoked_by: actor)
  end

  def sign_out!
    update!(signed_out_at: Time.current) if signed_out_at.blank?
  end

  def touch_activity!
    update_columns(last_seen_at: Time.current, updated_at: Time.current)
  end
end
