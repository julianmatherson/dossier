module ApplicationHelper
  def status_badge(value)
    content_tag(:span, value.to_s.humanize, class: "status-badge status-badge--#{value.to_s.dasherize}")
  end

  def money_cents(value)
    number_to_currency(value.to_i / 100.0)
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
end
