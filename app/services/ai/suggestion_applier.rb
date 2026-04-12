module Ai
  class SuggestionApplier
    AUTO_OPERATIONAL_EVENT_TYPES = %w[invoice_overdue].freeze

    def self.call(...)
      new(...).call
    end

    def initialize(suggestion:, reviewer: nil, auto: false)
      @suggestion = suggestion
      @reviewer = reviewer
      @auto = auto
      @workspace = suggestion.workspace
    end

    def call
      return @suggestion if @suggestion.applied?

      applied_record = nil

      @suggestion.transaction do
        applied_record = apply_suggestion!
        @suggestion.update!(
          status: "applied",
          applied_record: applied_record,
          reviewer: @reviewer,
          reviewed_at: Time.current
        )

        write_audit!(auditable: @suggestion, action: "ai_suggestion_applied", changes: { applied_record: applied_record&.class&.name, applied_record_id: applied_record&.id, auto: @auto })
        write_ai_events!(applied_record)
      end

      applied_record
    rescue StandardError => error
      @suggestion.update_columns(
        status: "failed",
        reviewer_id: @reviewer&.id,
        reviewed_at: Time.current,
        proposed_payload_jsonb: @suggestion.proposed_payload_jsonb.merge("failure" => error.message),
        updated_at: Time.current
      )
      write_audit!(auditable: @suggestion, action: "ai_suggestion_failed", changes: { error: error.message, auto: @auto })
      raise
    end

    private

    def apply_suggestion!
      case @suggestion.suggestion_type
      when "task"
        apply_task_suggestion!
      when "case_record"
        apply_case_record_suggestion!
      when "recovery_sequence"
        apply_recovery_sequence_suggestion!
      when "event"
        apply_event_suggestion!
      else
        @suggestion
      end
    end

    def apply_task_suggestion!
      payload = @suggestion.proposed_payload_jsonb
      subject = payload["subject_type"].present? ? resolve_polymorphic_record(payload["subject_type"], payload["subject_id"]) : @suggestion.subject
      case_record = payload["case_record_id"].present? ? @workspace.case_records.find(payload["case_record_id"]) : nil

      existing_task = @workspace.tasks.open_statuses.find_by(
        title: payload["title"].presence || @suggestion.title,
        case_record: case_record,
        subject: subject
      )
      return existing_task if existing_task.present?

      @workspace.tasks.create!(
        title: payload["title"].presence || @suggestion.title,
        description: payload["description"].presence || @suggestion.summary,
        due_on: parse_due_on(payload["due_on"]),
        status: payload["status"].presence || "open",
        priority: payload["priority"].presence || "normal",
        source: @auto ? "ai_auto" : "ai_suggested",
        subject: subject,
        case_record: case_record,
        assignee: resolve_user(payload["assignee_id"]),
        created_by: @reviewer,
        ai_suggestion: @suggestion,
        metadata_jsonb: task_metadata(payload)
      )
    end

    def apply_case_record_suggestion!
      payload = @suggestion.proposed_payload_jsonb
      case_record = @workspace.case_records.create!(
        customer: resolve_record(@workspace.customers, payload["customer_id"]),
        job: resolve_record(@workspace.jobs, payload["job_id"]),
        appointment: resolve_record(@workspace.appointments, payload["appointment_id"]),
        invoice: resolve_record(@workspace.invoices, payload["invoice_id"]),
        assignee: resolve_user(payload["assignee_id"]),
        opened_by: @reviewer,
        title: payload["title"].presence || @suggestion.title,
        summary: payload["summary"].presence || @suggestion.summary,
        status: payload["status"].presence || "open",
        priority: payload["priority"].presence || "normal",
        case_type: payload["case_type"].presence || "general",
        outcome: payload["outcome"].presence || "pending",
        due_at: parse_time(payload["due_at"]),
        evidence_requirements_jsonb: Array(payload["evidence_requirements"])
      )

      EventWriter.call(
        workspace: @workspace,
        event_type: "case_opened",
        actor: @reviewer,
        subject: case_record,
        channel: "ai",
        payload: { summary: "Case opened from AI suggestion: #{case_record.title}." },
        metadata: ai_metadata
      )

      Array(payload["task_blueprints"]).each do |task_payload|
        @workspace.tasks.create!(
          title: task_payload["title"],
          description: task_payload["description"],
          case_record: case_record,
          subject: case_record,
          priority: task_payload["priority"].presence || "normal",
          source: "ai_suggested",
          created_by: @reviewer,
          ai_suggestion: @suggestion
        )
      end

      case_record
    end

    def apply_recovery_sequence_suggestion!
      payload = @suggestion.proposed_payload_jsonb
      subject = resolve_polymorphic_record(payload["subject_type"], payload["subject_id"]) || @suggestion.subject

      @workspace.recovery_sequences.create!(
        subject: subject,
        sequence_type: payload["sequence_type"].presence || "ai_triage_follow_up",
        status: payload["status"].presence || "draft",
        started_at: parse_time(payload["started_at"]),
        last_step_at: parse_time(payload["last_step_at"]),
        metadata_jsonb: payload.fetch("metadata", {}).to_h
      )
    end

    def apply_event_suggestion!
      payload = @suggestion.proposed_payload_jsonb
      event_type = payload["event_type"].to_s
      raise ArgumentError, "event type is required" if event_type.blank?
      raise ArgumentError, "event type is not allowed for AI promotion" unless allowed_event_type?(event_type)

      EventWriter.call(
        workspace: @workspace,
        event_type: event_type,
        actor: @reviewer,
        subject: @suggestion.subject,
        channel: "ai",
        payload: payload.fetch("payload", {}).to_h.merge("summary" => payload["summary"].presence || @suggestion.summary),
        metadata: ai_metadata
      )
    end

    def write_ai_events!(applied_record)
      if applied_record.is_a?(Task)
        EventWriter.call(
          workspace: @workspace,
          event_type: "ai_task_created",
          actor: @reviewer,
          subject: applied_record,
          channel: "ai",
          payload: {
            summary: "AI created task: #{applied_record.title}.",
            task_id: applied_record.id,
            suggestion_id: @suggestion.id
          },
          metadata: ai_metadata
        )
      end

      return if @auto

      EventWriter.call(
        workspace: @workspace,
        event_type: "ai_suggestion_approved",
        actor: @reviewer,
        subject: applied_record || @suggestion.subject || @suggestion,
        channel: "ai",
        payload: {
          summary: "AI suggestion approved: #{@suggestion.title}.",
          suggestion_id: @suggestion.id
        },
        metadata: ai_metadata
      )
    end

    def task_metadata(payload)
      payload.fetch("metadata", {}).to_h.merge(
        "detector_key" => payload["detector_key"],
        "ai_run_id" => @suggestion.ai_run_id
      ).compact
    end

    def write_audit!(auditable:, action:, changes:)
      AuditEntry.create!(
        workspace: @workspace,
        user: @reviewer,
        auditable: auditable,
        action: action,
        changes_jsonb: changes
      )
    end

    def allowed_event_type?(event_type)
      return true if event_type.start_with?("ai_")
      return false unless Ai::Settings.event_authority_mode(@workspace) == "auto_operational"

      Ai::Settings.event_whitelist(@workspace).include?(event_type) && AUTO_OPERATIONAL_EVENT_TYPES.include?(event_type)
    end

    def ai_metadata
      {
        ai_run_id: @suggestion.ai_run_id,
        ai_suggestion_id: @suggestion.id
      }
    end

    def parse_due_on(value)
      return if value.blank?

      value.is_a?(Date) ? value : Date.parse(value.to_s)
    rescue ArgumentError
      nil
    end

    def parse_time(value)
      return if value.blank?
      return value if value.is_a?(Time) || value.is_a?(ActiveSupport::TimeWithZone)

      Time.zone.parse(value.to_s)
    rescue ArgumentError
      nil
    end

    def resolve_user(id)
      return if id.blank?

      @workspace.users.find_by(id: id)
    end

    def resolve_record(scope, id)
      return if id.blank?

      scope.find_by(id: id)
    end

    def resolve_polymorphic_record(type, id)
      return if type.blank? || id.blank?

      klass = type.safe_constantize
      return if klass.blank? || !klass.reflect_on_association(:workspace)

      klass.find_by(id: id, workspace_id: @workspace.id)
    end
  end
end
