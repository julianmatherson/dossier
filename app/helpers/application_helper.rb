module ApplicationHelper
  def action_icon(name)
    paths = case name.to_sym
    when :edit
      [
        tag.path(
          d: "M3 21h6",
          fill: "none",
          stroke: "currentColor",
          "stroke-linecap": "round",
          "stroke-linejoin": "round",
          "stroke-width": "2"
        ),
        tag.path(
          d: "M14.5 4.5a2.12 2.12 0 1 1 3 3L8 17l-4 1 1-4Z",
          fill: "none",
          stroke: "currentColor",
          "stroke-linecap": "round",
          "stroke-linejoin": "round",
          "stroke-width": "2"
        )
      ]
    when :trash
      [
        tag.path(
          d: "M4 7h16",
          fill: "none",
          stroke: "currentColor",
          "stroke-linecap": "round",
          "stroke-linejoin": "round",
          "stroke-width": "2"
        ),
        tag.path(
          d: "M9 4h6l1 3H8l1-3Z",
          fill: "none",
          stroke: "currentColor",
          "stroke-linecap": "round",
          "stroke-linejoin": "round",
          "stroke-width": "2"
        ),
        tag.path(
          d: "M6 7l1 13h10l1-13",
          fill: "none",
          stroke: "currentColor",
          "stroke-linecap": "round",
          "stroke-linejoin": "round",
          "stroke-width": "2"
        ),
        tag.path(
          d: "M10 11v5",
          fill: "none",
          stroke: "currentColor",
          "stroke-linecap": "round",
          "stroke-linejoin": "round",
          "stroke-width": "2"
        ),
        tag.path(
          d: "M14 11v5",
          fill: "none",
          stroke: "currentColor",
          "stroke-linecap": "round",
          "stroke-linejoin": "round",
          "stroke-width": "2"
        )
      ]
    else
      raise ArgumentError, "Unknown action icon: #{name}"
    end

    content_tag(
      :svg,
      safe_join(paths),
      class: "icon-action__glyph",
      viewBox: "0 0 24 24",
      fill: "none",
      xmlns: "http://www.w3.org/2000/svg",
      aria: { hidden: true }
    )
  end

  def appointment_date_range(appointment)
    starts_at = appointment.starts_at.in_time_zone
    ends_at = appointment.ends_at&.in_time_zone
    start_day = I18n.l(starts_at, format: "%A, %B %-d, %Y")
    start_time = I18n.l(starts_at, format: "%-I:%M %p")

    return "#{start_day} at #{start_time}" unless ends_at.present?

    end_day = I18n.l(ends_at, format: "%A, %B %-d, %Y")
    end_time = I18n.l(ends_at, format: "%-I:%M %p")

    if starts_at.to_date == ends_at.to_date
      "#{start_day} · #{start_time} to #{end_time}"
    else
      "#{start_day} at #{start_time} through #{end_day} at #{end_time}"
    end
  end

  def page_tutorial_key
    "#{controller_path}##{action_name}"
  end

  def page_tutorial_data
    @page_tutorial_data ||= begin
      path = Rails.root.join("config", "training_pages.yml")
      path.exist? ? (YAML.safe_load(path.read, aliases: false) || {}) : {}
    end
  end

  def page_tutorial_for
    page_tutorial_data[page_tutorial_key]
  end

  def page_tutorial_storage_id
    [ current_user&.id, current_workspace&.id ].compact.join(":")
  end

  def status_badge(value)
    content_tag(:span, value.to_s.humanize, class: "status-badge status-badge--#{value.to_s.dasherize}")
  end

  def money_cents(value)
    number_to_currency(value.to_i / 100.0)
  end

  def modal_link_data(frame: "modal")
    { turbo_frame: frame }
  end

  def workspace_record_path(record)
    return if record.blank?

    case record
    when Customer
      workspace_customer_path(workspace_slug: current_workspace.slug, id: record)
    when Job
      workspace_job_path(workspace_slug: current_workspace.slug, id: record)
    when Appointment
      workspace_appointment_path(workspace_slug: current_workspace.slug, id: record)
    when Invoice
      workspace_invoice_path(workspace_slug: current_workspace.slug, id: record)
    when CaseRecord
      workspace_case_record_path(workspace_slug: current_workspace.slug, id: record)
    when RecoverySequence
      workspace_recovery_sequence_path(workspace_slug: current_workspace.slug, id: record)
    when ActionLink
      workspace_settings_action_links_path(workspace_slug: current_workspace.slug)
    when Integration, WebhookDelivery
      workspace_settings_integrations_path(workspace_slug: current_workspace.slug)
    when Testimonial
      workspace_testimonial_path(workspace_slug: current_workspace.slug, id: record)
    when TestimonialRequest
      workspace_testimonial_request_path(workspace_slug: current_workspace.slug, id: record)
    end
  end

  def task_subject_label(task)
    record = task.subject || task.case_record
    return "Internal task" if record.blank?

    record_label(record)
  end

  def record_label(record)
    return if record.blank?

    record.try(:title) || record.try(:display_name) || record.try(:number) || record.class.name.humanize
  end

  def timeline_summary(event)
    payload = event.payload_jsonb || {}

    payload["summary"] ||
      payload["title"] ||
      payload["note"] ||
      payload["status"] ||
      event.subject.try(:title) ||
      event.subject.try(:display_name) ||
      event.channel.to_s.humanize
  end

  def time_zone_default
    "Central Time (US & Canada)"
  end
end
