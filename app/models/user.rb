class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  attr_accessor :business_name, :workspace_name

  enum :system_role, { member: 0, platform_admin: 1 }, default: :member

  has_many :memberships, dependent: :destroy
  has_many :user_sessions, dependent: :destroy
  has_many :accounts, -> { distinct }, through: :memberships
  has_many :workspaces, -> { distinct }, through: :memberships
  has_many :created_customers, class_name: "Customer", foreign_key: :created_by_id, inverse_of: :created_by, dependent: :nullify
  has_many :owned_jobs, class_name: "Job", foreign_key: :owner_id, inverse_of: :owner, dependent: :nullify
  has_many :assigned_appointments, class_name: "Appointment", foreign_key: :assigned_user_id, inverse_of: :assigned_user, dependent: :nullify
  has_many :opened_cases, class_name: "CaseRecord", foreign_key: :opened_by_id, inverse_of: :opened_by, dependent: :nullify
  has_many :assigned_cases, class_name: "CaseRecord", foreign_key: :assignee_id, inverse_of: :assignee, dependent: :nullify
  has_many :assigned_tasks, class_name: "Task", foreign_key: :assignee_id, inverse_of: :assignee, dependent: :nullify
  has_many :created_tasks, class_name: "Task", foreign_key: :created_by_id, inverse_of: :created_by, dependent: :nullify
  has_many :ai_runs, foreign_key: :actor_id, inverse_of: :actor, dependent: :nullify
  has_many :reviewed_ai_suggestions, class_name: "AiSuggestion", foreign_key: :reviewer_id, inverse_of: :reviewer, dependent: :nullify
  has_many :audit_entries, dependent: :nullify

  validates :first_name, :last_name, presence: true

  MFA_CODE_TTL = 10.minutes
  PRIVILEGED_LOCKOUT_THRESHOLD = 5
  PRIVILEGED_LOCKOUT_WINDOW = 15.minutes

  def full_name
    [ first_name, last_name ].compact.join(" ").presence || email
  end

  def requires_mfa?(membership = nil)
    platform_admin? || membership&.role&.key == "owner" || memberships.active.joins(:role).where(roles: { key: "owner" }).exists?
  end

  def mfa_enrolled?
    mfa_enabled_at.present?
  end

  def privileged_locked?
    privileged_locked_until_at.present? && privileged_locked_until_at.future?
  end

  def issue_mfa_code!
    code = format("%06d", SecureRandom.random_number(1_000_000))

    update!(
      mfa_code_digest: self.class.mfa_digest_for(code),
      mfa_code_sent_at: Time.current,
      mfa_code_expires_at: MFA_CODE_TTL.from_now
    )

    code
  end

  def valid_mfa_code?(code)
    return false if code.blank? || mfa_code_digest.blank? || mfa_code_expires_at.blank? || mfa_code_expires_at.past?

    ActiveSupport::SecurityUtils.secure_compare(mfa_code_digest, self.class.mfa_digest_for(code.to_s.strip))
  end

  def clear_mfa_code!
    update!(mfa_code_digest: nil, mfa_code_sent_at: nil, mfa_code_expires_at: nil)
  end

  def enable_mfa!
    update!(mfa_enabled_at: Time.current, mfa_delivery_method: "email")
  end

  def record_failed_privileged_attempt!
    attempts = privileged_failed_attempts.to_i + 1
    attributes = { privileged_failed_attempts: attempts }
    attributes[:privileged_locked_until_at] = PRIVILEGED_LOCKOUT_WINDOW.from_now if attempts >= PRIVILEGED_LOCKOUT_THRESHOLD
    update!(attributes)
  end

  def reset_privileged_failures!
    update_columns(privileged_failed_attempts: 0, privileged_locked_until_at: nil, updated_at: Time.current)
  end

  def self.mfa_digest_for(code)
    Digest::SHA256.hexdigest("mfa-code:#{Rails.application.secret_key_base}:#{code}")
  end
end
