class Workspace < ApplicationRecord
  enum :status, { active: "active", paused: "paused", archived: "archived" }, default: :active, validate: true

  belongs_to :account

  has_many :memberships, dependent: :destroy
  has_many :users, -> { distinct }, through: :memberships
  has_many :customers, dependent: :destroy
  has_many :jobs, dependent: :destroy
  has_many :appointments, dependent: :destroy
  has_many :invoices, dependent: :destroy
  has_one :invoice_profile, dependent: :destroy
  has_many :payments, dependent: :destroy
  has_many :payment_attempts, dependent: :destroy
  has_many :policy_templates, dependent: :destroy
  has_many :policy_acknowledgments, dependent: :destroy
  has_many :action_links, dependent: :destroy
  has_many :events, dependent: :destroy
  has_many :audit_entries, dependent: :destroy
  has_many :attachments, dependent: :destroy
  has_many :messages, dependent: :destroy
  has_many :case_records, class_name: "CaseRecord", dependent: :destroy
  has_many :tasks, class_name: "Task", dependent: :destroy
  has_many :case_tasks, class_name: "CaseTask"
  has_many :testimonial_requests, dependent: :destroy
  has_many :testimonials, dependent: :destroy
  has_many :recovery_sequences, dependent: :destroy
  has_many :integrations, dependent: :destroy
  has_many :webhook_deliveries, dependent: :destroy
  has_many :ai_runs, dependent: :destroy
  has_many :ai_suggestions, dependent: :destroy
  has_one :ai_provider_credential, dependent: :destroy

  validates :name, :slug, :time_zone, presence: true

  def ai_settings
    Ai::Settings.load_for(self)
  end

  def ai_enabled?
    Ai::Settings.enabled?(self)
  end
end
