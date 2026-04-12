module Ai
  class TriageRunner
    DETECTOR_CONFIDENCE = {
      "invoice_without_recovery" => 0.97,
      "appointment_needs_follow_up" => 0.94,
      "no_show_without_case" => 0.91,
      "stale_job_follow_up" => 0.92,
      "completed_job_needs_testimonial" => 0.88,
      "case_missing_evidence_tasks" => 0.93,
      "action_link_attention" => 0.9,
      "integration_delivery_failure" => 0.89
    }.freeze

    def self.call(...)
      new(...).call
    end

    def initialize(workspace:, actor: nil, trigger_mode: "manual", source: nil)
      @workspace = workspace
      @actor = actor
      @trigger_mode = trigger_mode
      @source = source
    end

    def call
      raise Ai::Provider::Error, "AI assist is disabled for this workspace" unless Ai::Settings.enabled?(@workspace)

      run = create_run!
      created_suggestions = []

      run.transaction do
        detector_suggestions.each do |attributes|
          created_suggestions << create_or_apply_suggestion!(run, attributes)
        end

        run.update!(
          status: "completed",
          completed_at: Time.current,
          output_jsonb: {
            created_suggestion_ids: created_suggestions.flatten.compact.map(&:id),
            suggestion_count: created_suggestions.flatten.compact.size
          }
        )
      end

      run
    rescue StandardError => error
      run&.update!(status: "failed", completed_at: Time.current, error_message: error.message)
      raise
    end

    private

    def create_run!
      context = Ai::ContextBuilder.call(
        workspace: @workspace,
        source: @source,
        redaction_mode: @workspace.ai_settings["redaction_mode"]
      )

      @workspace.ai_runs.create!(
        actor: @actor,
        source: @source,
        trigger_mode: @trigger_mode,
        run_type: "triage",
        status: "running",
        provider_key: @workspace.ai_settings["provider_key"],
        provider_model: @workspace.ai_settings["model_name"],
        prompt_version: @workspace.ai_settings["prompt_version"],
        redaction_policy: normalize_redaction_policy,
        input_fingerprint: Digest::SHA256.hexdigest(context.to_json),
        output_jsonb: {},
        usage_jsonb: {},
        metadata_jsonb: { source_type: @source&.class&.name },
        started_at: Time.current
      )
    end

    def detector_suggestions
      [
        *invoice_without_recovery,
        *appointment_needs_follow_up,
        *no_show_without_case,
        *stale_job_follow_up,
        *completed_job_needs_testimonial,
        *case_missing_evidence_tasks,
        *action_link_attention,
        *integration_delivery_failure
      ]
    end

    def create_or_apply_suggestion!(run, attributes)
      return if pending_or_applied_suggestion_exists?(attributes[:dedupe_key])

      payload = attributes.fetch(:payload, {}).deep_stringify_keys
      suggestion = @workspace.ai_suggestions.create!(
        ai_run: run,
        subject: attributes[:subject],
        suggestion_type: attributes[:suggestion_type],
        status: "pending",
        confidence: attributes[:confidence],
        title: attributes[:title],
        summary: attributes[:summary],
        proposed_payload_jsonb: payload,
        dedupe_key: attributes[:dedupe_key]
      )

      write_signal_event!(suggestion, payload["detector_key"])

      if auto_task?(attributes.merge(payload: payload))
        Ai::SuggestionApplier.call(suggestion: suggestion, reviewer: @actor, auto: true)
      end

      suggestion
    end

    def write_signal_event!(suggestion, detector_key)
      EventWriter.call(
        workspace: @workspace,
        event_type: "ai_signal_detected",
        actor: @actor,
        subject: suggestion.subject,
        channel: "ai",
        payload: {
          summary: "AI detected an operational signal: #{suggestion.title}.",
          detector_key: detector_key,
          suggestion_id: suggestion.id,
          confidence: suggestion.confidence.to_f
        },
        metadata: {
          ai_run_id: suggestion.ai_run_id,
          ai_suggestion_id: suggestion.id
        }
      )
    end

    def auto_task?(attributes)
      detector_key = attributes[:payload]["detector_key"]
      return false unless attributes[:suggestion_type] == "task"
      return false unless Ai::Settings.detector_automation_for(@workspace, detector_key) == "auto_task"

      attributes[:confidence].to_f >= Ai::Settings.auto_task_threshold(@workspace)
    end

    def pending_or_applied_suggestion_exists?(dedupe_key)
      @workspace.ai_suggestions.where(dedupe_key: dedupe_key, status: %w[pending applied]).exists?
    end

    def invoice_without_recovery
      return [] unless Ai::Settings.detector_enabled?(@workspace, "invoice_without_recovery")

      @workspace.invoices.where(status: %w[overdue uncollectible]).filter_map do |invoice|
        next if @workspace.recovery_sequences.where(subject: invoice, status: %w[draft active paused]).exists?

        build_task_suggestion(
          detector_key: "invoice_without_recovery",
          subject: invoice,
          title: "Review recovery plan for #{invoice.number}",
          summary: "#{invoice.number} is #{invoice.status.humanize.downcase} with no active recovery sequence.",
          priority: invoice.uncollectible? ? "urgent" : "high",
          due_on: Date.current,
          dedupe_suffix: invoice.id
        )
      end
    end

    def appointment_needs_follow_up
      return [] unless Ai::Settings.detector_enabled?(@workspace, "appointment_needs_follow_up")

      appointments = @workspace.appointments
        .where(starts_at: Time.current..48.hours.from_now)
        .where(status: %w[scheduled confirmed])

      appointments.filter_map do |appointment|
        missing_confirmation = appointment.confirmed_at.blank? && appointment.scheduled?
        missing_policy = @workspace.policy_templates.where(active: true).exists? &&
          !@workspace.policy_acknowledgments.where(customer: appointment.customer, appointment: appointment, status: "acknowledged").exists?
        next unless missing_confirmation || missing_policy

        needs = []
        needs << "confirmation" if missing_confirmation
        needs << "policy acknowledgment" if missing_policy

        build_task_suggestion(
          detector_key: "appointment_needs_follow_up",
          subject: appointment,
          title: "Confirm #{appointment.customer.display_name} before the appointment",
          summary: "Appointment starts soon and is still missing #{needs.to_sentence}.",
          priority: "high",
          due_on: Date.current,
          dedupe_suffix: appointment.id
        )
      end
    end

    def no_show_without_case
      return [] unless Ai::Settings.detector_enabled?(@workspace, "no_show_without_case")

      @workspace.appointments.where(status: "no_show").filter_map do |appointment|
        next if @workspace.case_records.where(appointment: appointment).exists?

        {
          suggestion_type: "case_record",
          subject: appointment,
          confidence: DETECTOR_CONFIDENCE.fetch("no_show_without_case"),
          title: "Open a no-show case for #{appointment.customer.display_name}",
          summary: "The appointment was marked no-show without a linked case record.",
          dedupe_key: "case_record:no_show_without_case:Appointment:#{appointment.id}",
          payload: {
            detector_key: "no_show_without_case",
            title: "No-show follow-up for #{appointment.customer.display_name}",
            summary: "Document the no-show, related policy acknowledgments, and next recovery steps.",
            customer_id: appointment.customer_id,
            job_id: appointment.job_id,
            appointment_id: appointment.id,
            case_type: "no_show",
            priority: "high",
            evidence_requirements: [ "Confirmation history", "Cancellation or no-show policy", "Appointment notes" ],
            task_blueprints: [
              { title: "Collect confirmation proof", description: "Capture reminders, confirmations, and policy acknowledgments.", priority: "high" },
              { title: "Decide follow-up path", description: "Choose whether to reschedule, bill a fee, or close the issue.", priority: "normal" }
            ]
          }
        }
      end
    end

    def stale_job_follow_up
      return [] unless Ai::Settings.detector_enabled?(@workspace, "stale_job_follow_up")

      @workspace.jobs.where(status: %w[draft scheduled in_progress]).where("ends_on < ?", Date.current).filter_map do |job|
        build_task_suggestion(
          detector_key: "stale_job_follow_up",
          subject: job,
          title: "Close the loop on #{job.title}",
          summary: "#{job.title} has passed its planned end date but is still marked #{job.status.humanize.downcase}.",
          priority: "normal",
          due_on: Date.current,
          dedupe_suffix: job.id
        )
      end
    end

    def completed_job_needs_testimonial
      return [] unless Ai::Settings.detector_enabled?(@workspace, "completed_job_needs_testimonial")

      @workspace.jobs.where(status: "completed").filter_map do |job|
        next unless @workspace.invoices.where(job: job, status: "paid").exists?
        next if @workspace.testimonial_requests.where(job: job).exists?

        build_task_suggestion(
          detector_key: "completed_job_needs_testimonial",
          subject: job,
          title: "Prepare a testimonial follow-up for #{job.customer.display_name}",
          summary: "The job is complete, at least one invoice is paid, and no testimonial request has been started yet.",
          priority: "low",
          due_on: Date.current + 1.day,
          dedupe_suffix: job.id,
          automation: "suggest"
        )
      end
    end

    def case_missing_evidence_tasks
      return [] unless Ai::Settings.detector_enabled?(@workspace, "case_missing_evidence_tasks")

      @workspace.case_records.where(status: %w[open in_review]).filter_map do |case_record|
        next if case_record.evidence_requirements_jsonb.blank?
        next if @workspace.case_tasks.where(case_record: case_record, status: %w[open in_progress blocked]).exists?

        build_task_suggestion(
          detector_key: "case_missing_evidence_tasks",
          subject: case_record,
          case_record: case_record,
          title: "Gather evidence for #{case_record.title}",
          summary: "The case lists evidence requirements but has no active follow-up task.",
          priority: "high",
          due_on: Date.current,
          description: Array(case_record.evidence_requirements_jsonb).join("\n"),
          dedupe_suffix: case_record.id
        )
      end
    end

    def action_link_attention
      return [] unless Ai::Settings.detector_enabled?(@workspace, "action_link_attention")

      window = 2.days.from_now
      links = @workspace.action_links.where(status: %w[pending viewed]).where("expires_at <= ? OR status = ? OR access_count >= ?", window, "viewed", 3)

      links.filter_map do |action_link|
        build_task_suggestion(
          detector_key: "action_link_attention",
          subject: action_link,
          title: "Follow up on #{action_link.action_type.humanize.downcase} link",
          summary: "This action link is expiring soon or has been viewed without completion.",
          priority: "normal",
          due_on: Date.current,
          dedupe_suffix: action_link.id
        )
      end
    end

    def integration_delivery_failure
      return [] unless Ai::Settings.detector_enabled?(@workspace, "integration_delivery_failure")

      recent_failures = @workspace.webhook_deliveries.where(status: %w[failed ignored]).where("created_at >= ?", 7.days.ago)
      groups = recent_failures.group_by { |delivery| delivery.integration || delivery.provider }

      groups.filter_map do |integration_or_provider, deliveries|
        next if deliveries.size < 2

        integration = integration_or_provider.is_a?(Integration) ? integration_or_provider : @workspace.integrations.find_by(provider: integration_or_provider)
        next if integration.present? && !integration.connected?

        subject = integration || deliveries.max_by(&:created_at)
        build_task_suggestion(
          detector_key: "integration_delivery_failure",
          subject: subject,
          title: "Review #{subject.try(:provider).presence || "integration"} delivery failures",
          summary: "Multiple webhook deliveries failed or were ignored in the last week.",
          priority: "high",
          due_on: Date.current,
          dedupe_suffix: subject.id
        )
      end
    end

    def build_task_suggestion(detector_key:, subject:, title:, summary:, priority:, due_on:, dedupe_suffix:, description: nil, case_record: nil, automation: nil)
      {
        suggestion_type: "task",
        subject: subject,
        confidence: DETECTOR_CONFIDENCE.fetch(detector_key),
        title: title,
        summary: summary,
        dedupe_key: "task:#{detector_key}:#{subject.class.name}:#{dedupe_suffix}",
        payload: {
          detector_key: detector_key,
          title: title,
          description: description.presence || summary,
          due_on: due_on&.iso8601,
          priority: priority,
          subject_type: subject.class.name,
          subject_id: subject.id,
          case_record_id: case_record&.id,
          automation: automation.presence || Ai::Settings.detector_automation_for(@workspace, detector_key)
        }.compact
      }
    end

    def normalize_redaction_policy
      case @workspace.ai_settings["redaction_mode"]
      when "full_context"
        "full_context"
      when "metadata_only"
        "metadata_only"
      else
        "redacted"
      end
    end
  end
end
