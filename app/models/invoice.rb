class Invoice < ApplicationRecord
  enum :status, {
    draft: "draft",
    issued: "issued",
    overdue: "overdue",
    paid: "paid",
    uncollectible: "uncollectible"
  }, default: :draft, validate: true

  belongs_to :workspace
  belongs_to :customer
  belongs_to :job, optional: true

  has_many :payments, dependent: :destroy
  has_many :payment_attempts, dependent: :destroy

  validates :number, presence: true, uniqueness: { scope: :workspace_id }
  validate :job_matches_customer

  before_validation :assign_default_number, on: :create
  before_validation :normalize_amounts
  before_validation :normalize_custom_fields
  before_validation :normalize_policy_snapshot
  before_validation :default_issued_at

  def custom_fields_for_form(profile: nil)
    fields = custom_fields_jsonb.presence || profile&.build_custom_fields_snapshot
    Array(fields)
  end

  def ensure_custom_fields_from(profile)
    return if custom_fields_jsonb.present? || profile.blank?

    self.custom_fields_jsonb = profile.build_custom_fields_snapshot
  end

  def sync_policy_snapshot!
    return self.policy_snapshot_jsonb = [] if workspace.blank? || customer.blank?

    acknowledgments = workspace.policy_acknowledgments.acknowledged.includes(:policy_template, :appointment).where(customer: customer)
    matching_acknowledgments = acknowledgments.select do |acknowledgment|
      acknowledgment.appointment.blank? || job.blank? || acknowledgment.appointment.job_id == job_id
    end

    latest_by_template = matching_acknowledgments.group_by(&:policy_template_id).values.map do |records|
      records.max_by { |record| record.acknowledged_at || record.created_at }
    end

    self.policy_snapshot_jsonb = latest_by_template.sort_by do |record|
      [ record.acknowledged_at || record.created_at, record.policy_template.name ]
    end.reverse.map do |record|
      {
        "policy_template_id" => record.policy_template_id,
        "name" => record.policy_template.name,
        "category" => record.policy_template.category,
        "version" => record.policy_template.version,
        "body" => record.policy_template.body,
        "acknowledged_at" => record.acknowledged_at&.iso8601,
        "appointment_id" => record.appointment_id,
        "appointment_starts_at" => record.appointment&.starts_at&.iso8601
      }
    end
  end

  private

  def assign_default_number
    return if number.present? || workspace.blank?

    sequence = workspace.invoices.count + 1

    loop do
      self.number = format("INV-%04d", sequence)
      break unless workspace.invoices.exists?(number: number)

      sequence += 1
    end
  end

  def normalize_amounts
    self.total_cents = total_cents.to_i
    self.balance_cents = balance_cents.nil? ? total_cents : balance_cents.to_i
  end

  def normalize_custom_fields
    self.custom_fields_jsonb = Array(custom_fields_jsonb).filter_map do |field|
      normalized_field = field.respond_to?(:to_h) ? field.to_h : field
      label = normalized_field.is_a?(Hash) ? normalized_field["label"].presence || normalized_field[:label].presence : nil
      next if label.blank?

      {
        "label" => label.to_s.strip,
        "value" => normalized_field.is_a?(Hash) ? (normalized_field["value"].presence || normalized_field[:value].presence || "").to_s.strip : ""
      }
    end
  end

  def normalize_policy_snapshot
    self.policy_snapshot_jsonb = Array(policy_snapshot_jsonb).filter_map do |entry|
      normalized_entry = entry.respond_to?(:to_h) ? entry.to_h : entry
      next unless normalized_entry.is_a?(Hash)

      name = normalized_entry["name"].presence || normalized_entry[:name].presence
      body = normalized_entry["body"].presence || normalized_entry[:body].presence
      next if name.blank? || body.blank?

      {
        "policy_template_id" => normalized_entry["policy_template_id"] || normalized_entry[:policy_template_id],
        "name" => name.to_s,
        "category" => (normalized_entry["category"] || normalized_entry[:category]).to_s,
        "version" => (normalized_entry["version"] || normalized_entry[:version]).to_i,
        "body" => body.to_s,
        "acknowledged_at" => normalized_entry["acknowledged_at"] || normalized_entry[:acknowledged_at],
        "appointment_id" => normalized_entry["appointment_id"] || normalized_entry[:appointment_id],
        "appointment_starts_at" => normalized_entry["appointment_starts_at"] || normalized_entry[:appointment_starts_at]
      }
    end
  end

  def default_issued_at
    self.issued_at ||= Time.current if status.present? && status != "draft"
  end

  def job_matches_customer
    return if job.blank? || customer.blank?
    return if job.customer_id == customer_id

    errors.add(:job_id, "must belong to the selected customer")
  end
end
