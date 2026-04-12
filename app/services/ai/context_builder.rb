module Ai
  class ContextBuilder
    def self.call(...)
      new(...).call
    end

    def initialize(workspace:, source: nil, redaction_mode: nil, digest_inputs: [])
      @workspace = workspace
      @source = source
      @redaction_mode = redaction_mode.presence || @workspace.ai_settings.fetch("redaction_mode", "redacted")
      @digest_inputs = Array(digest_inputs).map(&:to_s)
    end

    def call
      {
        "workspace" => workspace_payload,
        "summary" => workspace_summary,
        "source" => serialize_record(@source),
        "highlights" => highlights_payload,
        "digest_inputs" => serialized_digest_inputs
      }.compact
    end

    private

    def workspace_payload
      {
        "id" => @workspace.id,
        "name" => @workspace.name,
        "vertical" => @workspace.vertical,
        "time_zone" => @workspace.time_zone
      }
    end

    def workspace_summary
      {
        "customers" => @workspace.customers.count,
        "jobs" => @workspace.jobs.count,
        "appointments" => @workspace.appointments.count,
        "invoices" => @workspace.invoices.count,
        "open_cases" => @workspace.case_records.where(status: %w[open in_review]).count,
        "open_tasks" => @workspace.tasks.open_statuses.count,
        "at_risk_invoices" => @workspace.invoices.where(status: %w[overdue uncollectible]).count
      }
    end

    def highlights_payload
      {
        "at_risk_invoices" => @workspace.invoices.where(status: %w[overdue uncollectible]).limit(5).map { |record| serialize_record(record) },
        "upcoming_appointments" => @workspace.appointments.where("starts_at <= ?", 2.days.from_now).where(status: %w[scheduled confirmed]).order(:starts_at).limit(5).map { |record| serialize_record(record) },
        "open_cases" => @workspace.case_records.where(status: %w[open in_review]).order(updated_at: :desc).limit(5).map { |record| serialize_record(record) }
      }
    end

    def serialized_digest_inputs
      @digest_inputs.map do |input|
        case @redaction_mode
        when "full_context"
          input
        when "metadata_only"
          "[metadata-only input omitted]"
        else
          input.truncate(240)
        end
      end
    end

    def serialize_record(record)
      return if record.blank?

      serializer = :"serialize_#{record.class.name.underscore}"
      respond_to?(serializer, true) ? send(serializer, record) : base_payload(record)
    end

    def base_payload(record)
      payload = {
        "type" => record.class.name,
        "id" => record.id,
        "label" => record.try(:title) || record.try(:display_name) || record.try(:number) || record.class.name
      }
      payload["workspace_id"] = record.workspace_id if record.respond_to?(:workspace_id)
      payload.compact
    end

    def serialize_customer(customer)
      base_payload(customer).merge(
        "name" => customer.display_name,
        "status" => customer.status,
        "email" => redact_email(customer.email),
        "phone" => redact_phone(customer.phone),
        "notes" => redact_text(customer.notes)
      ).compact
    end

    def serialize_job(job)
      base_payload(job).merge(
        "title" => job.title,
        "status" => job.status,
        "customer_id" => job.customer_id,
        "starts_on" => job.starts_on&.iso8601,
        "ends_on" => job.ends_on&.iso8601,
        "scope_summary" => redact_text(job.scope_summary)
      ).compact
    end

    def serialize_appointment(appointment)
      base_payload(appointment).merge(
        "status" => appointment.status,
        "customer_id" => appointment.customer_id,
        "job_id" => appointment.job_id,
        "starts_at" => appointment.starts_at&.iso8601,
        "ends_at" => appointment.ends_at&.iso8601,
        "confirmed_at" => appointment.confirmed_at&.iso8601,
        "notes" => redact_text(appointment.notes)
      ).compact
    end

    def serialize_invoice(invoice)
      base_payload(invoice).merge(
        "number" => invoice.number,
        "status" => invoice.status,
        "customer_id" => invoice.customer_id,
        "job_id" => invoice.job_id,
        "due_on" => invoice.due_on&.iso8601,
        "total_cents" => invoice.total_cents,
        "balance_cents" => invoice.balance_cents,
        "notes" => redact_text(invoice.notes)
      ).compact
    end

    def serialize_case_record(case_record)
      base_payload(case_record).merge(
        "title" => case_record.title,
        "status" => case_record.status,
        "priority" => case_record.priority,
        "case_type" => case_record.case_type,
        "due_at" => case_record.due_at&.iso8601,
        "summary" => redact_text(case_record.summary),
        "evidence_requirements" => Array(case_record.evidence_requirements_jsonb)
      ).compact
    end

    def serialize_task(task)
      base_payload(task).merge(
        "title" => task.title,
        "status" => task.status,
        "priority" => task.priority,
        "source" => task.source,
        "due_on" => task.due_on&.iso8601,
        "case_id" => task.case_id,
        "subject_type" => task.subject_type,
        "subject_id" => task.subject_id,
        "description" => redact_text(task.description)
      ).compact
    end

    def serialize_policy_template(policy_template)
      base_payload(policy_template).merge(
        "name" => policy_template.name,
        "category" => policy_template.category,
        "active" => policy_template.active,
        "body" => redact_text(policy_template.body)
      ).compact
    end

    def serialize_policy_acknowledgment(policy_acknowledgment)
      base_payload(policy_acknowledgment).merge(
        "status" => policy_acknowledgment.status,
        "customer_id" => policy_acknowledgment.customer_id,
        "appointment_id" => policy_acknowledgment.appointment_id,
        "policy_template_id" => policy_acknowledgment.policy_template_id
      ).compact
    end

    def serialize_action_link(action_link)
      base_payload(action_link).merge(
        "action_type" => action_link.action_type,
        "status" => action_link.status,
        "expires_at" => action_link.expires_at&.iso8601,
        "sent_to" => redact_email(action_link.sent_to),
        "access_count" => action_link.access_count
      ).compact
    end

    def serialize_message(message)
      base_payload(message).merge(
        "channel" => message.channel,
        "direction" => message.direction,
        "status" => message.status,
        "body" => redact_text(message.body)
      ).compact
    end

    def serialize_attachment(attachment)
      base_payload(attachment).merge(
        "attachment_kind" => attachment.attachment_kind,
        "title" => attachment.title,
        "content_type" => attachment.content_type,
        "byte_size" => attachment.byte_size
      ).compact
    end

    def serialize_recovery_sequence(recovery_sequence)
      base_payload(recovery_sequence).merge(
        "sequence_type" => recovery_sequence.sequence_type,
        "status" => recovery_sequence.status,
        "subject_type" => recovery_sequence.subject_type,
        "subject_id" => recovery_sequence.subject_id,
        "metadata" => recovery_sequence.metadata_jsonb
      ).compact
    end

    def serialize_integration(integration)
      base_payload(integration).merge(
        "provider" => integration.provider,
        "status" => integration.status,
        "connected_at" => integration.connected_at&.iso8601
      ).compact
    end

    def serialize_webhook_delivery(webhook_delivery)
      base_payload(webhook_delivery).merge(
        "provider" => webhook_delivery.provider,
        "status" => webhook_delivery.status,
        "event_type" => webhook_delivery.event_type,
        "external_id" => webhook_delivery.external_id,
        "failure_reason" => redact_text(webhook_delivery.failure_reason)
      ).compact
    end

    def redact_email(value)
      return if value.blank?
      return value if @redaction_mode == "full_context"
      return "[email omitted]" if @redaction_mode == "metadata_only"

      local, domain = value.split("@", 2)
      return "[email redacted]" if domain.blank?

      "#{local.to_s.first}***@#{domain}"
    end

    def redact_phone(value)
      return if value.blank?
      return value if @redaction_mode == "full_context"
      return "[phone omitted]" if @redaction_mode == "metadata_only"

      suffix = value.to_s.gsub(/\D/, "").last(4)
      suffix.present? ? "***-***-#{suffix}" : "[phone redacted]"
    end

    def redact_text(value)
      return if value.blank?
      return value if @redaction_mode == "full_context"
      return "[text omitted]" if @redaction_mode == "metadata_only"

      "[redacted freeform text]"
    end
  end
end
