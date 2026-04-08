class CaseRecord < ApplicationRecord
  self.table_name = "cases"

  attribute :case_type, :string, default: "general"
  attribute :outcome, :string, default: "pending"
  attribute :due_at, :datetime
  attribute :evidence_requirements_jsonb, default: -> { [] }

  enum :status, { open: "open", in_review: "in_review", resolved: "resolved", closed: "closed" }, default: :open, validate: true
  enum :priority, { low: "low", normal: "normal", high: "high", urgent: "urgent" }, default: :normal, validate: true
  enum :case_type, {
    general: "general",
    dispute: "dispute",
    no_show: "no_show",
    refund: "refund",
    payment_recovery: "payment_recovery",
    scope_change: "scope_change"
  }, default: :general, validate: true
  enum :outcome, {
    pending: "pending",
    recovered: "recovered",
    resolved_in_favor: "resolved_in_favor",
    written_off: "written_off",
    customer_closed: "customer_closed"
  }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :customer, optional: true
  belongs_to :job, optional: true
  belongs_to :appointment, optional: true
  belongs_to :invoice, optional: true
  belongs_to :opened_by, class_name: "User", optional: true
  belongs_to :assignee, class_name: "User", optional: true

  has_many :case_tasks, class_name: "CaseTask", foreign_key: :case_id, dependent: :destroy, inverse_of: :case_record

  validates :title, presence: true

  before_validation :apply_related_record_context
  before_validation :normalize_evidence_requirements
  before_validation :default_opened_at
  validate :job_matches_customer
  validate :appointment_matches_customer_and_job
  validate :invoice_matches_customer_and_job

  def evidence_requirements_text
    @evidence_requirements_text || Array(evidence_requirements_jsonb).join("\n")
  end

  def evidence_requirements_text=(value)
    @evidence_requirements_text = value
    self.evidence_requirements_jsonb = value.to_s.lines.map(&:strip).reject(&:blank?)
  end

  private

  def apply_related_record_context
    self.customer ||= invoice&.customer || appointment&.customer || job&.customer
    self.job ||= invoice&.job || appointment&.job
  end

  def normalize_evidence_requirements
    self.evidence_requirements_jsonb = Array(evidence_requirements_jsonb).filter_map do |item|
      normalized = item.respond_to?(:to_str) ? item.to_str : item.to_s
      normalized.strip.presence
    end
  end

  def default_opened_at
    self.opened_at ||= Time.current
  end

  def job_matches_customer
    return if job.blank? || customer.blank? || job.customer_id == customer_id

    errors.add(:job_id, "must belong to the selected customer")
  end

  def appointment_matches_customer_and_job
    return if appointment.blank?

    if customer.present? && appointment.customer_id != customer_id
      errors.add(:appointment_id, "must belong to the selected customer")
    end

    if job.present? && appointment.job_id != job_id
      errors.add(:appointment_id, "must belong to the selected job")
    end
  end

  def invoice_matches_customer_and_job
    return if invoice.blank?

    if customer.present? && invoice.customer_id != customer_id
      errors.add(:invoice_id, "must belong to the selected customer")
    end

    if job.present? && invoice.job_id.present? && invoice.job_id != job_id
      errors.add(:invoice_id, "must belong to the selected job")
    end
  end
end
