def find_or_write_event!(workspace:, subject:, event_type:, occurred_at:, actor: nil, channel: "system", payload: {})
  event = workspace.events.find_or_initialize_by(event_type: event_type, subject: subject, occurred_at: occurred_at)
  return event if event.persisted?

  EventWriter.call(
    workspace: workspace,
    event_type: event_type,
    actor: actor,
    subject: subject,
    channel: channel,
    occurred_at: occurred_at,
    payload: payload
  )
end

ActiveRecord::Base.transaction do
  password = ENV.fetch("DOSSIER_DEMO_PASSWORD", "password123!")

  account = Account.find_or_create_by!(slug: "northline-studio") do |item|
    item.name = "Northline Studio"
    item.status = "active"
    item.onboarding_notes = "Demo account for the Dossier scaffold."
  end

  workspace = account.workspaces.find_or_create_by!(slug: "northline-studio-demo") do |item|
    item.name = "Northline Studio Demo"
    item.vertical = "photographer"
    item.time_zone = "Central Time (US & Canada)"
  end

  owner_role = account.roles.find_or_create_by!(key: "owner") do |item|
    item.name = "Owner"
    item.system = true
    item.permissions_jsonb = { all: true }
  end

  _operator_role = account.roles.find_or_create_by!(key: "operator") do |item|
    item.name = "Operator"
    item.system = true
    item.permissions_jsonb = { customers: true, jobs: true, appointments: true }
  end

  owner = User.find_or_initialize_by(email: "owner@dossier.local")
  owner.assign_attributes(
    first_name: "Northline",
    last_name: "Owner",
    time_zone: "Central Time (US & Canada)",
    system_role: :owner,
    password: password,
    password_confirmation: password
  )
  owner.save!

  Membership.find_or_create_by!(user: owner, account: account, workspace: workspace) do |item|
    item.role = owner_role
    item.status = "active"
    item.last_active_at = Time.current
  end

  deposit_policy = workspace.policy_templates.find_or_create_by!(name: "Session Deposit Policy") do |item|
    item.category = "deposit"
    item.body = "A signed deposit reserves the appointment and documents acceptance of reschedule and cancellation terms."
    item.active = true
  end

  customer_a = workspace.customers.find_or_create_by!(email: "harper@example.com") do |item|
    item.created_by = owner
    item.name = "Harper Lane"
    item.company_name = "Harper Lane Homes"
    item.phone = "312-555-0184"
    item.notes = "Completed luxury listing package with testimonial permission."
  end

  customer_b = workspace.customers.find_or_create_by!(email: "willow@example.com") do |item|
    item.created_by = owner
    item.name = "Nia Brooks"
    item.company_name = "Willow & Ash Events"
    item.phone = "312-555-0131"
    item.notes = "No-show consultation history with signed confirmation link."
  end

  customer_c = workspace.customers.find_or_create_by!(email: "clearview@example.com") do |item|
    item.created_by = owner
    item.name = "Dr. Elena Ruiz"
    item.company_name = "Clearview Med Spa"
    item.phone = "312-555-0119"
    item.notes = "Outstanding invoice and failed payment retry sequence."
  end

  job_a = workspace.jobs.find_or_create_by!(reference_number: "DOS-1001") do |item|
    item.customer = customer_a
    item.owner = owner
    item.title = "Luxury listing photo package"
    item.status = "completed"
    item.scope_summary = "Photography, twilight add-on, and MLS delivery."
    item.subtotal_cents = 240_000
    item.deposit_amount_cents = 60_000
    item.starts_on = Date.current - 10
    item.ends_on = Date.current - 8
  end

  job_b = workspace.jobs.find_or_create_by!(reference_number: "DOS-1002") do |item|
    item.customer = customer_b
    item.owner = owner
    item.title = "Wedding planning consult"
    item.status = "scheduled"
    item.scope_summary = "Initial consultation with signed confirmation requirement."
    item.subtotal_cents = 45_000
    item.deposit_amount_cents = 15_000
    item.starts_on = Date.current - 2
    item.ends_on = Date.current + 14
  end

  job_c = workspace.jobs.find_or_create_by!(reference_number: "DOS-1003") do |item|
    item.customer = customer_c
    item.owner = owner
    item.title = "Monthly campaign content package"
    item.status = "in_progress"
    item.scope_summary = "Ongoing creative support with monthly invoicing."
    item.subtotal_cents = 180_000
    item.deposit_amount_cents = 0
    item.starts_on = Date.current - 20
    item.ends_on = Date.current + 10
  end

  appointment_a = workspace.appointments.find_or_create_by!(job: job_a, customer: customer_a, starts_at: 9.days.ago.change(hour: 10)) do |item|
    item.assigned_user = owner
    item.ends_at = 9.days.ago.change(hour: 13)
    item.status = "completed"
    item.location = "Harper Lane property"
    item.confirmed_at = 10.days.ago
  end

  appointment_b = workspace.appointments.find_or_create_by!(job: job_b, customer: customer_b, starts_at: 1.day.ago.change(hour: 15)) do |item|
    item.assigned_user = owner
    item.ends_at = 1.day.ago.change(hour: 16)
    item.status = "no_show"
    item.location = "Zoom"
    item.confirmation_sent_at = 3.days.ago
    item.confirmed_at = 2.days.ago
    item.no_show_logged_at = 1.day.ago.change(hour: 16, min: 10)
  end

  appointment_c = workspace.appointments.find_or_create_by!(job: job_c, customer: customer_c, starts_at: 2.days.from_now.change(hour: 11)) do |item|
    item.assigned_user = owner
    item.ends_at = 2.days.from_now.change(hour: 12)
    item.status = "confirmed"
    item.location = "Clearview office"
    item.confirmed_at = Time.current
  end

  invoice_a = workspace.invoices.find_or_create_by!(number: "INV-1001") do |item|
    item.customer = customer_a
    item.job = job_a
    item.status = "paid"
    item.total_cents = 240_000
    item.balance_cents = 0
    item.issued_at = 11.days.ago
    item.paid_at = 8.days.ago
  end

  invoice_b = workspace.invoices.find_or_create_by!(number: "INV-1002") do |item|
    item.customer = customer_c
    item.job = job_c
    item.status = "overdue"
    item.total_cents = 180_000
    item.balance_cents = 85_000
    item.issued_at = 14.days.ago
    item.due_on = Date.current - 3
  end

  payment_a = workspace.payments.find_or_create_by!(invoice: invoice_a, provider_payment_id: "pi_demo_paid") do |item|
    item.provider = "stripe"
    item.amount_cents = 240_000
    item.status = "succeeded"
    item.paid_at = 8.days.ago
  end

  payment_b = workspace.payments.find_or_create_by!(invoice: invoice_b, provider_payment_id: "pi_demo_failed") do |item|
    item.provider = "stripe"
    item.amount_cents = 85_000
    item.status = "failed"
    item.failure_reason = "Card declined on retry."
  end

  workspace.payment_attempts.find_or_create_by!(invoice: invoice_b, payment: payment_b, provider_reference: "retry-001") do |item|
    item.status = "failed"
    item.attempted_at = 2.days.ago
    item.failure_code = "card_declined"
    item.failure_message = "The card was declined by the issuer."
  end

  action_link = workspace.action_links.find_or_create_by!(token: "deposit-demo-link") do |item|
    item.action_type = "deposit"
    item.subject = job_b
    item.status = "completed"
    item.sent_to = customer_b.email
    item.completed_at = 4.days.ago
    item.expires_at = 1.week.from_now
  end

  workspace.policy_acknowledgments.find_or_create_by!(policy_template: deposit_policy, customer: customer_b, appointment: appointment_b) do |item|
    item.action_link = action_link
    item.status = "acknowledged"
    item.acknowledged_at = 4.days.ago
    item.ip_address = "127.0.0.1"
    item.user_agent = "Demo seed"
  end

  testimonial_request = workspace.testimonial_requests.find_or_create_by!(token: "testimonial-demo-link") do |item|
    item.customer = customer_a
    item.job = job_a
    item.appointment = appointment_a
    item.delivery_channel = "email"
    item.status = "submitted"
    item.requested_at = 7.days.ago
    item.completed_at = 6.days.ago
    item.expires_at = 3.days.from_now
  end

  workspace.testimonials.find_or_create_by!(testimonial_request: testimonial_request, customer: customer_a) do |item|
    item.media_type = "text"
    item.quote_text = "Fast, organized, and easy to approve. We had every detail documented."
    item.permission_status = "approved"
    item.status = "approved"
    item.submitted_at = 6.days.ago
    item.tag_list = "real-estate,completion-proof"
  end

  recovery_sequence = workspace.recovery_sequences.find_or_create_by!(sequence_type: "overdue_invoice", subject: invoice_b) do |item|
    item.status = "active"
    item.started_at = 2.days.ago
    item.last_step_at = 1.day.ago
    item.metadata_jsonb = { cadence: "3-day follow-up", owner: owner.email }
  end

  case_record = workspace.case_records.find_or_create_by!(title: "No-show dispute review") do |item|
    item.customer = customer_b
    item.job = job_b
    item.opened_by = owner
    item.status = "in_review"
    item.priority = "high"
    item.summary = "Review no-show fee enforcement with confirmation history."
    item.opened_at = 1.day.ago
  end

  workspace.case_tasks.find_or_create_by!(case_record: case_record, title: "Prepare packet summary") do |item|
    item.assignee = owner
    item.status = "in_progress"
    item.description = "Compile appointment confirmation and acknowledgment records."
    item.due_on = Date.current + 1
  end

  %w[stripe twilio calendly gmail outlook].each do |provider|
    workspace.integrations.find_or_create_by!(provider: provider) do |item|
      item.status = provider == "stripe" ? "connected" : "disconnected"
      item.connected_at = 5.days.ago if provider == "stripe"
    end
  end

  find_or_write_event!(workspace: workspace, subject: customer_a, event_type: "inquiry_received", occurred_at: 12.days.ago, actor: owner, payload: { summary: "Harper Lane Homes was added as a customer." })
  find_or_write_event!(workspace: workspace, subject: job_a, event_type: "quote_sent", occurred_at: 11.days.ago, actor: owner, payload: { summary: "Luxury listing photo package opened." })
  find_or_write_event!(workspace: workspace, subject: appointment_b, event_type: "appointment_confirmed", occurred_at: 2.days.ago, actor: owner, payload: { summary: "Wedding planning consult was confirmed." })
  find_or_write_event!(workspace: workspace, subject: invoice_b, event_type: "payment_failed", occurred_at: 2.days.ago, actor: owner, payload: { summary: "Failed retry captured for INV-1002." })
  find_or_write_event!(workspace: workspace, subject: invoice_b, event_type: "invoice_overdue", occurred_at: 3.days.ago, actor: owner, payload: { summary: "INV-1002 moved into overdue state." })
  find_or_write_event!(workspace: workspace, subject: recovery_sequence, event_type: "recovery_sequence_started", occurred_at: 2.days.ago, actor: owner, payload: { summary: "Overdue invoice sequence started." })
  find_or_write_event!(workspace: workspace, subject: workspace.testimonials.first, event_type: "testimonial_received", occurred_at: 6.days.ago, actor: owner, payload: { summary: "Approved testimonial received from Harper Lane Homes." })
  find_or_write_event!(workspace: workspace, subject: customer_b, event_type: "evidence_exported", occurred_at: 1.day.ago, actor: owner, payload: { summary: "Evidence packet prepared for no-show dispute review." })
end

puts "Dossier demo seed complete."
