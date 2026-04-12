SEED_TIME_ZONE = "Central Time (US & Canada)"
DEFAULT_DEMO_PASSWORD = ENV.fetch("DOSSIER_DEMO_PASSWORD", "Password123!")
ADMIN_PASSWORD = "Password123!"

def upsert_record!(scope, lookup, attributes = {})
  record = scope.find_or_initialize_by(lookup)
  record.assign_attributes(attributes)
  record.save! if record.new_record? || record.changed?
  record
end

def upsert_action_link!(workspace:, token:, **attributes)
  upsert_record!(
    workspace.action_links,
    { lookup_token_digest: ActionLink.digest_for(token) },
    attributes.merge(token: token)
  )
end

def seed_time(days_from_today:, hour:, min: 0)
  Time.zone.local(Date.current.year, Date.current.month, Date.current.day, hour, min) + days_from_today.days
end

def seed_date(days_from_today:)
  Date.current + days_from_today.days
end

def ensure_roles!(account)
  {
    owner: upsert_record!(
      account.roles,
      { key: "owner" },
      name: "Owner",
      system: true,
      permissions_jsonb: { all: true }
    ),
    operator: upsert_record!(
      account.roles,
      { key: "operator" },
      name: "Operator",
      system: true,
      permissions_jsonb: { customers: true, jobs: true, appointments: true }
    )
  }
end

def ensure_user!(email:, first_name:, last_name:, system_role:, password:, time_zone: SEED_TIME_ZONE, mfa_enabled_at: nil)
  upsert_record!(
    User,
    { email: email },
    first_name: first_name,
    last_name: last_name,
    time_zone: time_zone,
    system_role: system_role,
    mfa_enabled_at: mfa_enabled_at,
    mfa_delivery_method: "email",
    password: password,
    password_confirmation: password
  )
end

def ensure_membership!(user:, account:, workspace:, role:, status:, invited_at: nil, last_active_at: nil)
  upsert_record!(
    Membership,
    {
      user: user,
      account: account,
      workspace: workspace
    },
    role: role,
    status: status,
    invited_at: invited_at,
    last_active_at: last_active_at
  )
end

def ensure_event!(workspace:, seed_key:, subject:, event_type:, occurred_at:, actor: nil, channel: "system", payload: {}, metadata: {})
  seed_metadata = { "seed_key" => seed_key }
  event = workspace.events.find_by("metadata_jsonb ->> 'seed_key' = ?", seed_key)
  return event if event.present?

  normalized_payload = payload.deep_stringify_keys
  normalized_metadata = metadata.deep_stringify_keys

  workspace.events.create!(
    actor: actor,
    subject: subject,
    event_type: event_type,
    channel: channel,
    occurred_at: occurred_at,
    payload_version: 1,
    payload_jsonb: normalized_payload,
    metadata_jsonb: seed_metadata.merge(normalized_metadata),
    immutable_hash: Digest::SHA256.hexdigest(
      [
        workspace.id,
        event_type,
        occurred_at.to_f,
        normalized_payload.to_json
      ].join(":")
    )
  )
end

ActiveRecord::Base.transaction do
  primary_account = upsert_record!(
    Account,
    { slug: "northline-studio" },
    name: "Northline Studio",
    status: "active",
    onboarding_notes: "Expanded demo account for the Dossier workspace shell."
  )

  primary_workspace = upsert_record!(
    primary_account.workspaces,
    { slug: "northline-studio-demo" },
    name: "Northline Studio Demo",
    vertical: "photographer",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    settings: {
      playbook: "timeline-first",
      seeded_at: Date.current.iso8601,
      ai: {
        enabled: true,
        provider_key: "fake",
        model_name: "dossier-fake-v1",
        prompt_version: "triage-v1",
        redaction_mode: "redacted",
        auto_create_task_threshold: 0.85,
        event_authority_mode: "signal_only",
        event_whitelist: [],
        detectors: Ai::Settings::DETECTOR_DEFAULTS
      }
    }
  )

  primary_roles = ensure_roles!(primary_account)

  owner = ensure_user!(
    email: "owner@dossier.local",
    first_name: "Northline",
    last_name: "Owner",
    system_role: :member,
    password: DEFAULT_DEMO_PASSWORD,
    mfa_enabled_at: Time.current
  )

  admin = ensure_user!(
    email: "admin@example.com",
    first_name: "Ada",
    last_name: "Admin",
    system_role: :platform_admin,
    password: ADMIN_PASSWORD,
    mfa_enabled_at: Time.current
  )

  ops_lead = ensure_user!(
    email: "ops.lead@example.com",
    first_name: "Morgan",
    last_name: "Lead",
    system_role: :member,
    password: DEFAULT_DEMO_PASSWORD
  )

  scheduler = ensure_user!(
    email: "scheduling@example.com",
    first_name: "Riley",
    last_name: "Schedule",
    system_role: :member,
    password: DEFAULT_DEMO_PASSWORD
  )

  billing = ensure_user!(
    email: "billing@example.com",
    first_name: "Quinn",
    last_name: "Billing",
    system_role: :member,
    password: DEFAULT_DEMO_PASSWORD
  )

  trainee = ensure_user!(
    email: "trainee@example.com",
    first_name: "Taylor",
    last_name: "Trainee",
    system_role: :member,
    password: DEFAULT_DEMO_PASSWORD
  )

  ensure_membership!(
    user: owner,
    account: primary_account,
    workspace: primary_workspace,
    role: primary_roles.fetch(:owner),
    status: "active",
    last_active_at: Time.current
  )

  ensure_membership!(
    user: admin,
    account: primary_account,
    workspace: primary_workspace,
    role: primary_roles.fetch(:operator),
    status: "active",
    last_active_at: Time.current
  )

  ensure_membership!(
    user: ops_lead,
    account: primary_account,
    workspace: primary_workspace,
    role: primary_roles.fetch(:operator),
    status: "active",
    last_active_at: 2.hours.ago
  )

  ensure_membership!(
    user: scheduler,
    account: primary_account,
    workspace: primary_workspace,
    role: primary_roles.fetch(:operator),
    status: "active",
    last_active_at: 4.hours.ago
  )

  ensure_membership!(
    user: billing,
    account: primary_account,
    workspace: primary_workspace,
    role: primary_roles.fetch(:operator),
    status: "active",
    last_active_at: 1.day.ago
  )

  ensure_membership!(
    user: trainee,
    account: primary_account,
    workspace: primary_workspace,
    role: primary_roles.fetch(:operator),
    status: "invited",
    invited_at: 2.days.ago
  )

  deposit_policy = upsert_record!(
    primary_workspace.policy_templates,
    { name: "Session Deposit Policy" },
    category: "deposit",
    content_mode: "form",
    version: 2,
    active: true,
    body: "A signed deposit reserves the appointment and documents acceptance of reschedule and cancellation terms."
  )

  cancellation_policy = upsert_record!(
    primary_workspace.policy_templates,
    { name: "Cancellation Window Policy" },
    category: "cancellation",
    content_mode: "form",
    version: 1,
    active: true,
    body: "Changes within 24 hours require documented approval or the no-show fee stays attached to the job record."
  )

  scope_change_policy = upsert_record!(
    primary_workspace.policy_templates,
    { name: "Scope Change Approval" },
    category: "scope_change",
    content_mode: "form",
    version: 1,
    active: true,
    body: "Scope additions must be approved through an action link before work, billing, or delivery status is updated."
  )

  completion_policy = upsert_record!(
    primary_workspace.policy_templates,
    { name: "Delivery Signoff Policy" },
    category: "completion",
    content_mode: "form",
    version: 1,
    active: true,
    body: "Completion approvals and file delivery confirmation are captured in the event ledger for evidence exports."
  )

  upsert_record!(
    InvoiceProfile,
    { workspace: primary_workspace },
    company_name: "Northline Studio",
    company_email: "billing@northline.demo",
    company_phone: "312-555-0140",
    company_address: "401 W Huron St\nChicago, IL 60654",
    default_message: "Thank you for working with Northline Studio. Payment details and accepted policies are captured below for reference.",
    default_terms: "Payment is due by the listed due date unless a signed extension is already on file. Fees and schedule commitments follow the policies acknowledged on the related job record.",
    field_definitions_jsonb: [
      { "label" => "Purchase order" },
      { "label" => "Service window" },
      { "label" => "Internal approver" }
    ]
  )

  customer_a = upsert_record!(
    primary_workspace.customers,
    { email: "harper@example.com" },
    created_by: owner,
    name: "Harper Lane",
    company_name: "Harper Lane Homes",
    phone: "312-555-0184",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    notes: "Completed luxury listing package with testimonial permission."
  )

  customer_b = upsert_record!(
    primary_workspace.customers,
    { email: "willow@example.com" },
    created_by: scheduler,
    name: "Nia Brooks",
    company_name: "Willow & Ash Events",
    phone: "312-555-0131",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    notes: "No-show consultation history with signed confirmation and cancellation records."
  )

  customer_c = upsert_record!(
    primary_workspace.customers,
    { email: "clearview@example.com" },
    created_by: owner,
    name: "Dr. Elena Ruiz",
    company_name: "Clearview Med Spa",
    phone: "312-555-0119",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    notes: "Outstanding invoice and failed payment retry sequence."
  )

  customer_d = upsert_record!(
    primary_workspace.customers,
    { email: "avery@example.com" },
    created_by: admin,
    name: "Mason Avery",
    company_name: "Avery Legal Group",
    phone: "312-555-0177",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    notes: "New brand refresh client currently in quote and kickoff prep."
  )

  customer_e = upsert_record!(
    primary_workspace.customers,
    { email: "june@example.com" },
    created_by: ops_lead,
    name: "June Patel",
    company_name: "Patel Interiors",
    phone: "312-555-0152",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    notes: "Completed staging workflow and video testimonial follow-up."
  )

  customer_f = upsert_record!(
    primary_workspace.customers,
    { email: "rowan@example.com" },
    created_by: ops_lead,
    name: "Rowan Kim",
    company_name: "Kim Performance Studio",
    phone: "312-555-0166",
    time_zone: SEED_TIME_ZONE,
    status: "lead",
    notes: "Warm lead converted from referral campaign and waiting on deposit."
  )

  customer_g = upsert_record!(
    primary_workspace.customers,
    { email: "elle@example.com" },
    created_by: billing,
    name: "Elle Morrison",
    company_name: "Morrison Collective",
    phone: "312-555-0144",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    notes: "Disputed invoice with chargeback prep and evidence packet work."
  )

  customer_h = upsert_record!(
    primary_workspace.customers,
    { email: "atlas@example.com" },
    created_by: owner,
    name: "Mateo Alvarez",
    company_name: "Atlas Renovation Group",
    phone: "312-555-0192",
    time_zone: SEED_TIME_ZONE,
    status: "archived",
    notes: "Archived customer after a completed contract year."
  )

  customer_i = upsert_record!(
    primary_workspace.customers,
    { email: "skyline@example.com" },
    created_by: scheduler,
    name: "Omar Fields",
    company_name: "Skyline Dental",
    phone: "312-555-0120",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    notes: "Recurring office photo subscription with upcoming appointments."
  )

  job_a = upsert_record!(
    primary_workspace.jobs,
    { reference_number: "DOS-1001" },
    customer: customer_a,
    owner: owner,
    title: "Luxury listing photo package",
    status: "completed",
    scope_summary: "Photography, twilight add-on, and MLS delivery.",
    subtotal_cents: 240_000,
    deposit_amount_cents: 60_000,
    starts_on: seed_date(days_from_today: -10),
    ends_on: seed_date(days_from_today: -8)
  )

  job_b = upsert_record!(
    primary_workspace.jobs,
    { reference_number: "DOS-1002" },
    customer: customer_b,
    owner: ops_lead,
    title: "Wedding planning consult",
    status: "scheduled",
    scope_summary: "Initial consultation with signed confirmation requirement and cancellation acknowledgment.",
    subtotal_cents: 45_000,
    deposit_amount_cents: 15_000,
    starts_on: seed_date(days_from_today: -2),
    ends_on: seed_date(days_from_today: 14)
  )

  job_c = upsert_record!(
    primary_workspace.jobs,
    { reference_number: "DOS-1003" },
    customer: customer_c,
    owner: owner,
    title: "Monthly campaign content package",
    status: "in_progress",
    scope_summary: "Ongoing creative support with monthly invoicing and mid-cycle scope approvals.",
    subtotal_cents: 180_000,
    deposit_amount_cents: 0,
    starts_on: seed_date(days_from_today: -20),
    ends_on: seed_date(days_from_today: 10)
  )

  job_d = upsert_record!(
    primary_workspace.jobs,
    { reference_number: "DOS-1004" },
    customer: customer_d,
    owner: admin,
    title: "Brand refresh kickoff",
    status: "draft",
    scope_summary: "New matter intake, kickoff planning, and approval-ready estimate.",
    subtotal_cents: 125_000,
    deposit_amount_cents: 30_000,
    starts_on: seed_date(days_from_today: 3),
    ends_on: seed_date(days_from_today: 28)
  )

  job_e = upsert_record!(
    primary_workspace.jobs,
    { reference_number: "DOS-1005" },
    customer: customer_e,
    owner: scheduler,
    title: "Staging and styling follow-up",
    status: "completed",
    scope_summary: "Room styling refresh, handoff gallery, and delivery signoff.",
    subtotal_cents: 95_000,
    deposit_amount_cents: 25_000,
    starts_on: seed_date(days_from_today: -6),
    ends_on: seed_date(days_from_today: -4)
  )

  job_f = upsert_record!(
    primary_workspace.jobs,
    { reference_number: "DOS-1006" },
    customer: customer_g,
    owner: billing,
    title: "Chargeback dispute review",
    status: "disputed",
    scope_summary: "Compile production notes, approvals, and invoice evidence for issuer response.",
    subtotal_cents: 96_000,
    deposit_amount_cents: 0,
    starts_on: seed_date(days_from_today: -15),
    ends_on: seed_date(days_from_today: -5)
  )

  job_g = upsert_record!(
    primary_workspace.jobs,
    { reference_number: "DOS-1007" },
    customer: customer_f,
    owner: ops_lead,
    title: "Summer launch retainer",
    status: "scheduled",
    scope_summary: "Campaign launch planning with deposit capture before production starts.",
    subtotal_cents: 120_000,
    deposit_amount_cents: 40_000,
    starts_on: seed_date(days_from_today: 4),
    ends_on: seed_date(days_from_today: 24)
  )

  job_h = upsert_record!(
    primary_workspace.jobs,
    { reference_number: "DOS-1008" },
    customer: customer_i,
    owner: owner,
    title: "Property photo subscription",
    status: "in_progress",
    scope_summary: "Recurring office media package with monthly on-site visits and approvals.",
    subtotal_cents: 210_000,
    deposit_amount_cents: 0,
    starts_on: seed_date(days_from_today: -3),
    ends_on: seed_date(days_from_today: 30)
  )

  appointment_a = upsert_record!(
    primary_workspace.appointments,
    { job: job_a, customer: customer_a, location: "Harper Lane property" },
    assigned_user: owner,
    starts_at: seed_time(days_from_today: -9, hour: 10),
    ends_at: seed_time(days_from_today: -9, hour: 13),
    status: "completed",
    confirmed_at: seed_time(days_from_today: -10, hour: 16),
    notes: "Delivered twilight and detail shots."
  )

  appointment_b = upsert_record!(
    primary_workspace.appointments,
    { job: job_b, customer: customer_b, location: "Zoom" },
    assigned_user: ops_lead,
    starts_at: seed_time(days_from_today: -1, hour: 15),
    ends_at: seed_time(days_from_today: -1, hour: 16),
    status: "no_show",
    confirmation_sent_at: seed_time(days_from_today: -3, hour: 11),
    confirmed_at: seed_time(days_from_today: -2, hour: 9),
    no_show_logged_at: seed_time(days_from_today: -1, hour: 16, min: 10),
    notes: "Client confirmed, then missed without notice."
  )

  appointment_c = upsert_record!(
    primary_workspace.appointments,
    { job: job_c, customer: customer_c, location: "Clearview office" },
    assigned_user: owner,
    starts_at: seed_time(days_from_today: 2, hour: 11),
    ends_at: seed_time(days_from_today: 2, hour: 12),
    status: "confirmed",
    confirmation_sent_at: seed_time(days_from_today: 0, hour: 9),
    confirmed_at: seed_time(days_from_today: 0, hour: 10),
    notes: "On-site campaign review and content pickup."
  )

  appointment_d = upsert_record!(
    primary_workspace.appointments,
    { job: job_d, customer: customer_d, location: "Downtown office" },
    assigned_user: admin,
    starts_at: seed_time(days_from_today: 5, hour: 14),
    ends_at: seed_time(days_from_today: 5, hour: 15),
    status: "scheduled",
    notes: "Kickoff and stakeholder alignment."
  )

  appointment_e = upsert_record!(
    primary_workspace.appointments,
    { job: job_e, customer: customer_e, location: "Patel showroom" },
    assigned_user: scheduler,
    starts_at: seed_time(days_from_today: -4, hour: 9),
    ends_at: seed_time(days_from_today: -4, hour: 11),
    status: "completed",
    confirmation_sent_at: seed_time(days_from_today: -5, hour: 10),
    confirmed_at: seed_time(days_from_today: -5, hour: 14),
    notes: "Final styling pass and gallery walkthrough."
  )

  appointment_f = upsert_record!(
    primary_workspace.appointments,
    { job: job_f, customer: customer_g, location: "Phone review" },
    assigned_user: billing,
    starts_at: seed_time(days_from_today: -6, hour: 13),
    ends_at: seed_time(days_from_today: -6, hour: 14),
    status: "cancelled",
    confirmation_sent_at: seed_time(days_from_today: -7, hour: 9),
    confirmed_at: seed_time(days_from_today: -7, hour: 10),
    notes: "Cancelled after chargeback escalation."
  )

  appointment_g = upsert_record!(
    primary_workspace.appointments,
    { job: job_g, customer: customer_f, location: "Kim Performance Studio" },
    assigned_user: ops_lead,
    starts_at: seed_time(days_from_today: 4, hour: 10),
    ends_at: seed_time(days_from_today: 4, hour: 12),
    status: "confirmed",
    confirmation_sent_at: seed_time(days_from_today: 0, hour: 8),
    confirmed_at: seed_time(days_from_today: 0, hour: 11),
    notes: "Deposit-cleared kickoff session."
  )

  appointment_h = upsert_record!(
    primary_workspace.appointments,
    { job: job_h, customer: customer_i, location: "Skyline Dental" },
    assigned_user: owner,
    starts_at: seed_time(days_from_today: 7, hour: 8),
    ends_at: seed_time(days_from_today: 7, hour: 10),
    status: "scheduled",
    notes: "Monthly office shoot and delivery checklist."
  )

  appointment_i = upsert_record!(
    primary_workspace.appointments,
    { job: job_b, customer: customer_b, location: "Willow & Ash studio" },
    assigned_user: scheduler,
    starts_at: seed_time(days_from_today: 10, hour: 15),
    ends_at: seed_time(days_from_today: 10, hour: 16),
    status: "confirmed",
    confirmation_sent_at: seed_time(days_from_today: 0, hour: 14),
    confirmed_at: seed_time(days_from_today: 0, hour: 15),
    notes: "Rescheduled consult after no-show."
  )

  invoice_a = upsert_record!(
    primary_workspace.invoices,
    { number: "INV-1001" },
    customer: customer_a,
    job: job_a,
    summary: "Luxury listing package delivery",
    status: "paid",
    total_cents: 240_000,
    balance_cents: 0,
    notes: "Final gallery delivery with licensed listing assets.",
    custom_fields_jsonb: [
      { "label" => "Purchase order", "value" => "PO-4412" },
      { "label" => "Service window", "value" => "March 20, 2026" }
    ],
    issued_at: seed_time(days_from_today: -11, hour: 9),
    due_on: seed_date(days_from_today: -7),
    paid_at: seed_time(days_from_today: -8, hour: 16)
  )

  invoice_b = upsert_record!(
    primary_workspace.invoices,
    { number: "INV-1002" },
    customer: customer_c,
    job: job_c,
    summary: "Monthly campaign production retainer",
    status: "overdue",
    total_cents: 180_000,
    balance_cents: 85_000,
    notes: "Retainer invoice covering content production and distribution.",
    custom_fields_jsonb: [
      { "label" => "Purchase order", "value" => "RET-88" },
      { "label" => "Internal approver", "value" => "Mina Patel" }
    ],
    issued_at: seed_time(days_from_today: -14, hour: 10),
    due_on: seed_date(days_from_today: -3)
  )

  invoice_c = upsert_record!(
    primary_workspace.invoices,
    { number: "INV-1003" },
    customer: customer_b,
    job: job_b,
    status: "issued",
    total_cents: 45_000,
    balance_cents: 15_000,
    issued_at: seed_time(days_from_today: -5, hour: 12),
    due_on: seed_date(days_from_today: 5)
  )

  invoice_d = upsert_record!(
    primary_workspace.invoices,
    { number: "INV-1004" },
    customer: customer_d,
    job: job_d,
    status: "draft",
    total_cents: 125_000,
    balance_cents: 125_000,
    due_on: seed_date(days_from_today: 12)
  )

  invoice_e = upsert_record!(
    primary_workspace.invoices,
    { number: "INV-1005" },
    customer: customer_g,
    job: job_f,
    status: "uncollectible",
    total_cents: 96_000,
    balance_cents: 96_000,
    issued_at: seed_time(days_from_today: -20, hour: 9),
    due_on: seed_date(days_from_today: -10)
  )

  invoice_f = upsert_record!(
    primary_workspace.invoices,
    { number: "INV-1006" },
    customer: customer_e,
    job: job_e,
    status: "paid",
    total_cents: 95_000,
    balance_cents: 0,
    issued_at: seed_time(days_from_today: -7, hour: 8),
    due_on: seed_date(days_from_today: -2),
    paid_at: seed_time(days_from_today: -3, hour: 15)
  )

  invoice_g = upsert_record!(
    primary_workspace.invoices,
    { number: "INV-1007" },
    customer: customer_f,
    job: job_g,
    status: "overdue",
    total_cents: 120_000,
    balance_cents: 120_000,
    issued_at: seed_time(days_from_today: -12, hour: 11),
    due_on: seed_date(days_from_today: -2)
  )

  invoice_h = upsert_record!(
    primary_workspace.invoices,
    { number: "INV-1008" },
    customer: customer_i,
    job: job_h,
    summary: "Monthly office shoot",
    status: "issued",
    total_cents: 210_000,
    balance_cents: 210_000,
    custom_fields_jsonb: [
      { "label" => "Service window", "value" => "Next Tuesday, 8-10 AM" },
      { "label" => "Internal approver", "value" => "Dr. Ramos" }
    ],
    issued_at: seed_time(days_from_today: -1, hour: 14),
    due_on: seed_date(days_from_today: 14)
  )

  payment_a = upsert_record!(
    primary_workspace.payments,
    { provider_payment_id: "pi_demo_paid_1001" },
    invoice: invoice_a,
    provider: "stripe",
    amount_cents: 240_000,
    status: "succeeded",
    paid_at: seed_time(days_from_today: -8, hour: 16)
  )

  payment_b = upsert_record!(
    primary_workspace.payments,
    { provider_payment_id: "pi_demo_failed_1002" },
    invoice: invoice_b,
    provider: "stripe",
    amount_cents: 85_000,
    status: "failed",
    failure_reason: "Card declined on retry."
  )

  payment_c = upsert_record!(
    primary_workspace.payments,
    { provider_payment_id: "pi_demo_partial_1003" },
    invoice: invoice_c,
    provider: "stripe",
    amount_cents: 30_000,
    status: "succeeded",
    paid_at: seed_time(days_from_today: -4, hour: 13)
  )

  payment_d = upsert_record!(
    primary_workspace.payments,
    { provider_payment_id: "pi_demo_paid_1006" },
    invoice: invoice_f,
    provider: "stripe",
    amount_cents: 95_000,
    status: "succeeded",
    paid_at: seed_time(days_from_today: -3, hour: 15)
  )

  payment_e = upsert_record!(
    primary_workspace.payments,
    { provider_payment_id: "pi_demo_failed_1007" },
    invoice: invoice_g,
    provider: "stripe",
    amount_cents: 40_000,
    status: "failed",
    failure_reason: "Insufficient funds during deposit capture."
  )

  payment_f = upsert_record!(
    primary_workspace.payments,
    { provider_payment_id: "pi_demo_refund_1006" },
    invoice: invoice_f,
    provider: "stripe",
    amount_cents: 10_000,
    status: "refunded",
    paid_at: seed_time(days_from_today: -2, hour: 10),
    failure_reason: "Partial goodwill refund after delivery delay."
  )

  upsert_record!(
    primary_workspace.payment_attempts,
    { provider_reference: "retry-1002-1" },
    invoice: invoice_b,
    payment: payment_b,
    status: "failed",
    attempted_at: seed_time(days_from_today: -2, hour: 9),
    failure_code: "card_declined",
    failure_message: "The card was declined by the issuer."
  )

  upsert_record!(
    primary_workspace.payment_attempts,
    { provider_reference: "capture-1003-1" },
    invoice: invoice_c,
    payment: payment_c,
    status: "succeeded",
    attempted_at: seed_time(days_from_today: -4, hour: 13)
  )

  upsert_record!(
    primary_workspace.payment_attempts,
    { provider_reference: "retry-1007-1" },
    invoice: invoice_g,
    payment: payment_e,
    status: "failed",
    attempted_at: seed_time(days_from_today: -1, hour: 8),
    failure_code: "insufficient_funds",
    failure_message: "Retry failed because the account had insufficient funds."
  )

  deposit_action_link = upsert_action_link!(
    workspace: primary_workspace,
    token: "deposit-demo-link",
    action_type: "deposit",
    subject: job_b,
    status: "completed",
    sent_to: customer_b.email,
    expires_at: seed_time(days_from_today: 7, hour: 18),
    completed_at: seed_time(days_from_today: -4, hour: 14),
    last_accessed_at: seed_time(days_from_today: -4, hour: 13)
  )

  completion_action_link = upsert_action_link!(
    workspace: primary_workspace,
    token: "completion-approval-link",
    action_type: "completion",
    subject: job_a,
    status: "completed",
    sent_to: customer_a.email,
    expires_at: seed_time(days_from_today: 5, hour: 18),
    completed_at: seed_time(days_from_today: -6, hour: 17),
    last_accessed_at: seed_time(days_from_today: -6, hour: 16)
  )

  scope_change_action_link = upsert_action_link!(
    workspace: primary_workspace,
    token: "scope-change-review-link",
    action_type: "scope_change",
    subject: job_c,
    status: "completed",
    sent_to: customer_c.email,
    expires_at: seed_time(days_from_today: 4, hour: 18),
    completed_at: seed_time(days_from_today: -1, hour: 11),
    last_accessed_at: seed_time(days_from_today: -1, hour: 10)
  )

  cancellation_action_link = upsert_action_link!(
    workspace: primary_workspace,
    token: "cancellation-policy-link",
    action_type: "policy_acknowledgment",
    subject: appointment_i,
    status: "pending",
    sent_to: customer_b.email,
    expires_at: seed_time(days_from_today: 9, hour: 18)
  )

  upsert_record!(
    primary_workspace.policy_acknowledgments,
    {
      policy_template: deposit_policy,
      customer: customer_b,
      appointment: appointment_b
    },
    action_link: deposit_action_link,
    status: "acknowledged",
    acknowledged_at: seed_time(days_from_today: -4, hour: 14),
    ip_address: "127.0.0.1",
    user_agent: "Expanded demo seed"
  )

  upsert_record!(
    primary_workspace.policy_acknowledgments,
    {
      policy_template: completion_policy,
      customer: customer_a,
      appointment: appointment_a
    },
    action_link: completion_action_link,
    status: "acknowledged",
    acknowledged_at: seed_time(days_from_today: -6, hour: 17),
    ip_address: "127.0.0.1",
    user_agent: "Expanded demo seed"
  )

  scope_change_acknowledgment = upsert_record!(
    primary_workspace.policy_acknowledgments,
    {
      policy_template: scope_change_policy,
      customer: customer_c,
      appointment: appointment_c
    },
    action_link: scope_change_action_link,
    status: "acknowledged",
    acknowledged_at: seed_time(days_from_today: -1, hour: 11),
    ip_address: "127.0.0.1",
    user_agent: "Expanded demo seed"
  )

  upsert_record!(
    primary_workspace.policy_acknowledgments,
    {
      policy_template: cancellation_policy,
      customer: customer_b,
      appointment: appointment_i
    },
    action_link: cancellation_action_link,
    status: "pending"
  )

  [ invoice_a, invoice_b ].each do |invoice|
    invoice.sync_policy_snapshot!
    invoice.save! if invoice.changed?
  end

  testimonial_request_a = upsert_record!(
    primary_workspace.testimonial_requests,
    { token: "testimonial-demo-link" },
    customer: customer_a,
    job: job_a,
    appointment: appointment_a,
    delivery_channel: "email",
    status: "submitted",
    requested_at: seed_time(days_from_today: -7, hour: 9),
    completed_at: seed_time(days_from_today: -6, hour: 12),
    expires_at: seed_time(days_from_today: 3, hour: 18)
  )

  testimonial_request_b = upsert_record!(
    primary_workspace.testimonial_requests,
    { token: "testimonial-video-link" },
    customer: customer_e,
    job: job_e,
    appointment: appointment_e,
    delivery_channel: "sms",
    status: "submitted",
    requested_at: seed_time(days_from_today: -2, hour: 10),
    completed_at: seed_time(days_from_today: -1, hour: 18),
    expires_at: seed_time(days_from_today: 6, hour: 18)
  )

  upsert_record!(
    primary_workspace.testimonial_requests,
    { token: "testimonial-expired-link" },
    customer: customer_d,
    job: job_d,
    appointment: appointment_d,
    delivery_channel: "email",
    status: "expired",
    requested_at: seed_time(days_from_today: -14, hour: 10),
    expires_at: seed_time(days_from_today: -2, hour: 18)
  )

  testimonial_a = upsert_record!(
    primary_workspace.testimonials,
    { testimonial_request: testimonial_request_a, customer: customer_a },
    media_type: "text",
    quote_text: "Fast, organized, and easy to approve. We had every detail documented.",
    permission_status: "approved",
    status: "approved",
    submitted_at: seed_time(days_from_today: -6, hour: 12),
    tag_list: "real-estate,completion-proof"
  )

  testimonial_b = upsert_record!(
    primary_workspace.testimonials,
    { testimonial_request: testimonial_request_b, customer: customer_e },
    media_type: "video",
    video_url: "https://example.com/videos/patel-interiors-demo",
    quote_text: "The signoff flow made delivery approvals effortless.",
    permission_status: "approved",
    status: "approved",
    submitted_at: seed_time(days_from_today: -1, hour: 18),
    tag_list: "interiors,video,delivery-approval"
  )

  recovery_sequence_a = upsert_record!(
    primary_workspace.recovery_sequences,
    { sequence_type: "overdue_invoice", subject: invoice_b },
    status: "active",
    started_at: seed_time(days_from_today: -2, hour: 8),
    last_step_at: seed_time(days_from_today: -1, hour: 9),
    metadata_jsonb: { cadence: "3-day follow-up", owner: billing.email }
  )

  recovery_sequence_b = upsert_record!(
    primary_workspace.recovery_sequences,
    { sequence_type: "deposit_follow_up", subject: invoice_g },
    status: "paused",
    started_at: seed_time(days_from_today: -1, hour: 8),
    last_step_at: seed_time(days_from_today: -1, hour: 16),
    metadata_jsonb: { cadence: "same-day retry", owner: ops_lead.email }
  )

  recovery_sequence_c = upsert_record!(
    primary_workspace.recovery_sequences,
    { sequence_type: "chargeback_response", subject: invoice_e },
    status: "completed",
    started_at: seed_time(days_from_today: -11, hour: 9),
    stopped_at: seed_time(days_from_today: -9, hour: 15),
    last_step_at: seed_time(days_from_today: -9, hour: 15),
    metadata_jsonb: { disposition: "submitted_to_issuer", owner: billing.email }
  )

  case_record_a = upsert_record!(
    primary_workspace.case_records,
    { title: "No-show dispute review" },
    customer: customer_b,
    job: job_b,
    opened_by: owner,
    status: "in_review",
    priority: "high",
    summary: "Review no-show fee enforcement with confirmation history and cancellation acknowledgment.",
    opened_at: seed_time(days_from_today: -1, hour: 17)
  )

  case_record_b = upsert_record!(
    primary_workspace.case_records,
    { title: "Chargeback response packet" },
    customer: customer_g,
    job: job_f,
    opened_by: billing,
    status: "open",
    priority: "urgent",
    summary: "Assemble proof set for issuer response and disputed service timeline.",
    opened_at: seed_time(days_from_today: -2, hour: 11)
  )

  case_record_c = upsert_record!(
    primary_workspace.case_records,
    { title: "Delivery sign-off follow-up" },
    customer: customer_e,
    job: job_e,
    opened_by: scheduler,
    status: "resolved",
    priority: "normal",
    summary: "Confirm gallery approval and note the partial goodwill refund.",
    opened_at: seed_time(days_from_today: -5, hour: 14),
    closed_at: seed_time(days_from_today: -3, hour: 12)
  )

  upsert_record!(
    primary_workspace.case_tasks,
    {
      case_record: case_record_a,
      title: "Prepare packet summary"
    },
    assignee: owner,
    status: "in_progress",
    description: "Compile appointment confirmation, acknowledgment, and no-show evidence.",
    due_on: seed_date(days_from_today: 1)
  )

  upsert_record!(
    primary_workspace.case_tasks,
    {
      case_record: case_record_b,
      title: "Draft chargeback chronology"
    },
    assignee: billing,
    status: "open",
    description: "Map payment attempts, service delivery, and customer approval trail.",
    due_on: seed_date(days_from_today: 2)
  )

  upsert_record!(
    primary_workspace.case_tasks,
    {
      case_record: case_record_c,
      title: "Attach approved gallery"
    },
    assignee: scheduler,
    status: "completed",
    description: "Store the customer approval screenshot alongside the final delivery packet.",
    due_on: seed_date(days_from_today: -3),
    completed_at: seed_time(days_from_today: -3, hour: 11)
  )

  integration_attributes = {
    "stripe" => {
      status: "connected",
      connected_at: seed_time(days_from_today: -40, hour: 10),
      last_synced_at: seed_time(days_from_today: -1, hour: 6),
      settings_jsonb: { account_label: "Northline Stripe" }
    },
    "twilio" => {
      status: "connected",
      connected_at: seed_time(days_from_today: -25, hour: 9),
      last_synced_at: seed_time(days_from_today: -1, hour: 7),
      settings_jsonb: { line: "+13125550100" }
    },
    "calendly" => {
      status: "error",
      connected_at: seed_time(days_from_today: -18, hour: 15),
      last_synced_at: seed_time(days_from_today: -2, hour: 12),
      settings_jsonb: { last_error: "signature_mismatch" }
    },
    "gmail" => {
      status: "connected",
      connected_at: seed_time(days_from_today: -30, hour: 13),
      last_synced_at: seed_time(days_from_today: -1, hour: 5),
      settings_jsonb: { mailbox: "ops@northline.demo" }
    },
    "outlook" => {
      status: "disconnected",
      settings_jsonb: {}
    }
  }

  stripe_integration = upsert_record!(
    primary_workspace.integrations,
    { provider: "stripe" },
    integration_attributes.fetch("stripe")
  )
  twilio_integration = upsert_record!(
    primary_workspace.integrations,
    { provider: "twilio" },
    integration_attributes.fetch("twilio")
  )
  calendly_integration = upsert_record!(
    primary_workspace.integrations,
    { provider: "calendly" },
    integration_attributes.fetch("calendly")
  )
  upsert_record!(
    primary_workspace.integrations,
    { provider: "gmail" },
    integration_attributes.fetch("gmail")
  )
  upsert_record!(
    primary_workspace.integrations,
    { provider: "outlook" },
    integration_attributes.fetch("outlook")
  )

  upsert_record!(
    primary_workspace.messages,
    { external_id: "msg-1001" },
    customer: customer_b,
    job: job_b,
    action_link: deposit_action_link,
    direction: "outbound",
    channel: "email",
    status: "delivered",
    body: "Deposit and confirmation link sent for the rescheduled consult.",
    sent_at: seed_time(days_from_today: -4, hour: 12),
    delivered_at: seed_time(days_from_today: -4, hour: 12, min: 2)
  )

  upsert_record!(
    primary_workspace.messages,
    { external_id: "msg-1002" },
    customer: customer_c,
    job: job_c,
    direction: "outbound",
    channel: "sms",
    status: "delivered",
    body: "Reminder: your campaign review is confirmed for tomorrow at 11:00 AM.",
    sent_at: seed_time(days_from_today: 0, hour: 9),
    delivered_at: seed_time(days_from_today: 0, hour: 9, min: 1)
  )

  upsert_record!(
    primary_workspace.messages,
    { external_id: "msg-1003" },
    customer: customer_c,
    job: job_c,
    direction: "outbound",
    channel: "email",
    status: "sent",
    body: "Invoice INV-1002 is overdue. The recovery sequence is active and a retry has been scheduled.",
    sent_at: seed_time(days_from_today: -2, hour: 10)
  )

  upsert_record!(
    primary_workspace.messages,
    { external_id: "msg-1004" },
    customer: customer_g,
    job: job_f,
    direction: "inbound",
    channel: "email",
    status: "delivered",
    body: "Client replied that the chargeback remains under review with the issuer.",
    sent_at: seed_time(days_from_today: -1, hour: 13),
    delivered_at: seed_time(days_from_today: -1, hour: 13)
  )

  upsert_record!(
    primary_workspace.messages,
    { external_id: "msg-1005" },
    job: job_f,
    direction: "outbound",
    channel: "internal",
    status: "draft",
    body: "Internal note: confirm whether the gallery approval screenshot is attached before packet export."
  )

  attachment_a = upsert_record!(
    primary_workspace.attachments,
    { attachable: job_a, title: "Signed listing agreement" },
    attachment_kind: "contract",
    file_key: "demo/evidence/harper-listing-agreement.pdf",
    content_type: "application/pdf",
    byte_size: 284_000,
    uploaded_at: seed_time(days_from_today: -12, hour: 15)
  )

  upsert_record!(
    primary_workspace.attachments,
    { attachable: case_record_a, title: "No-show confirmation transcript" },
    attachment_kind: "timeline_note",
    file_key: "demo/evidence/no-show-transcript.txt",
    content_type: "text/plain",
    byte_size: 18_400,
    uploaded_at: seed_time(days_from_today: -1, hour: 17, min: 30)
  )

  upsert_record!(
    primary_workspace.attachments,
    { attachable: job_e, title: "Delivery approval screenshot" },
    attachment_kind: "approval",
    file_key: "demo/evidence/delivery-approval.png",
    content_type: "image/png",
    byte_size: 162_000,
    uploaded_at: seed_time(days_from_today: -3, hour: 10)
  )

  upsert_record!(
    primary_workspace.attachments,
    { attachable: case_record_b, title: "Chargeback email export" },
    attachment_kind: "evidence",
    file_key: "demo/evidence/chargeback-email-export.eml",
    content_type: "message/rfc822",
    byte_size: 52_000,
    uploaded_at: seed_time(days_from_today: -2, hour: 12)
  )

  upsert_record!(
    primary_workspace.audit_entries,
    { auditable: customer_a, action: "customer_created" },
    user: owner,
    reason: "Imported from referral intake form.",
    changes_jsonb: { status: "active", source: "referral" }
  )

  upsert_record!(
    primary_workspace.audit_entries,
    { auditable: job_b, action: "job_created" },
    user: ops_lead,
    changes_jsonb: { status: "scheduled", reference_number: "DOS-1002" }
  )

  upsert_record!(
    primary_workspace.audit_entries,
    { auditable: invoice_b, action: "invoice_reviewed" },
    user: billing,
    reason: "Moved into active recovery handling.",
    changes_jsonb: { status: "overdue", balance_cents: 85_000 }
  )

  upsert_record!(
    primary_workspace.audit_entries,
    { auditable: case_record_b, action: "case_opened" },
    user: billing,
    changes_jsonb: { status: "open", priority: "urgent" }
  )

  upsert_record!(
    primary_workspace.webhook_deliveries,
    { provider: "stripe", idempotency_key: "stripe-inv-1002-failed" },
    workspace: primary_workspace,
    integration: stripe_integration,
    event_type: "invoice.payment_failed",
    external_id: "evt_demo_1002",
    signature_valid: true,
    processed_at: seed_time(days_from_today: -2, hour: 9),
    status: "processed",
    payload_jsonb: { invoice_number: "INV-1002", amount_due_cents: 85_000 }
  )

  upsert_record!(
    primary_workspace.webhook_deliveries,
    { provider: "twilio", idempotency_key: "twilio-msg-1002-delivered" },
    workspace: primary_workspace,
    integration: twilio_integration,
    event_type: "message.delivered",
    external_id: "SM1002",
    signature_valid: true,
    processed_at: seed_time(days_from_today: 0, hour: 9, min: 1),
    status: "processed",
    payload_jsonb: { external_id: "msg-1002", to: customer_c.phone }
  )

  upsert_record!(
    primary_workspace.webhook_deliveries,
    { provider: "calendly", idempotency_key: "calendly-invitee-1004" },
    workspace: primary_workspace,
    integration: calendly_integration,
    event_type: "invitee.created",
    external_id: "cal_demo_1004",
    signature_valid: false,
    processed_at: seed_time(days_from_today: -2, hour: 12),
    status: "failed",
    failure_reason: "Signature mismatch while verifying webhook payload.",
    payload_jsonb: { appointment_reference: "DOS-1004", customer: customer_d.company_name }
  )

  upsert_record!(
    primary_workspace.webhook_deliveries,
    { provider: "stripe", idempotency_key: "stripe-refund-1006" },
    workspace: primary_workspace,
    integration: stripe_integration,
    event_type: "charge.refunded",
    external_id: "evt_demo_refund_1006",
    signature_valid: true,
    processed_at: seed_time(days_from_today: -2, hour: 10),
    status: "processed",
    payload_jsonb: { invoice_number: "INV-1006", amount_refunded_cents: 10_000 }
  )

  [
    {
      seed_key: "northline-inquiry-harper",
      subject: customer_a,
      event_type: "inquiry_received",
      occurred_at: seed_time(days_from_today: -12, hour: 9),
      actor: owner,
      payload: { summary: "Harper Lane Homes was added as a customer after an intake inquiry." }
    },
    {
      seed_key: "northline-quote-job-a",
      subject: job_a,
      event_type: "quote_sent",
      occurred_at: seed_time(days_from_today: -11, hour: 9),
      actor: owner,
      payload: { summary: "Luxury listing photo package quote was sent for review." }
    },
    {
      seed_key: "northline-terms-willow",
      subject: scope_change_acknowledgment,
      event_type: "terms_acknowledged",
      occurred_at: seed_time(days_from_today: -1, hour: 11),
      actor: owner,
      payload: { summary: "Scope change terms were acknowledged before new work was added." }
    },
    {
      seed_key: "northline-deposit-requested",
      subject: job_b,
      event_type: "deposit_requested",
      occurred_at: seed_time(days_from_today: -5, hour: 12),
      actor: ops_lead,
      payload: { summary: "Deposit request was sent for the rescheduled consult." }
    },
    {
      seed_key: "northline-deposit-paid",
      subject: payment_a,
      event_type: "deposit_paid",
      occurred_at: seed_time(days_from_today: -8, hour: 16),
      actor: owner,
      payload: { summary: "Northline recorded a successful deposit payment." }
    },
    {
      seed_key: "northline-appointment-confirmed",
      subject: appointment_i,
      event_type: "appointment_confirmed",
      occurred_at: seed_time(days_from_today: 0, hour: 15),
      actor: scheduler,
      payload: { summary: "Rescheduled consult appointment was confirmed." }
    },
    {
      seed_key: "northline-reminder-sent",
      subject: appointment_c,
      event_type: "reminder_sent",
      occurred_at: seed_time(days_from_today: 0, hour: 9),
      actor: scheduler,
      payload: { summary: "Campaign review reminder sent by SMS." }
    },
    {
      seed_key: "northline-file-uploaded",
      subject: attachment_a,
      event_type: "file_uploaded",
      occurred_at: seed_time(days_from_today: -12, hour: 15),
      actor: owner,
      payload: { summary: "Signed listing agreement added to the work record." }
    },
    {
      seed_key: "northline-service-started",
      subject: job_c,
      event_type: "service_started",
      occurred_at: seed_time(days_from_today: -6, hour: 8),
      actor: owner,
      payload: { summary: "Monthly campaign production moved into active delivery." }
    },
    {
      seed_key: "northline-service-completed",
      subject: job_a,
      event_type: "service_completed",
      occurred_at: seed_time(days_from_today: -8, hour: 18),
      actor: owner,
      payload: { summary: "Luxury listing package marked complete after final delivery." }
    },
    {
      seed_key: "northline-customer-approval",
      subject: job_a,
      event_type: "customer_approval_received",
      occurred_at: seed_time(days_from_today: -6, hour: 17),
      actor: owner,
      payload: { summary: "Customer approved the delivered gallery and closeout." }
    },
    {
      seed_key: "northline-invoice-generated",
      subject: invoice_h,
      event_type: "invoice_generated",
      occurred_at: seed_time(days_from_today: -1, hour: 14),
      actor: billing,
      payload: { summary: "INV-1008 generated with the office shoot workflow fields." }
    },
    {
      seed_key: "northline-payment-failed",
      subject: invoice_b,
      event_type: "payment_failed",
      occurred_at: seed_time(days_from_today: -2, hour: 9),
      actor: billing,
      payload: { summary: "Failed retry captured for INV-1002." }
    },
    {
      seed_key: "northline-invoice-overdue",
      subject: invoice_b,
      event_type: "invoice_overdue",
      occurred_at: seed_time(days_from_today: -3, hour: 8),
      actor: billing,
      payload: { summary: "INV-1002 moved into overdue state." }
    },
    {
      seed_key: "northline-recovery-started",
      subject: recovery_sequence_a,
      event_type: "recovery_sequence_started",
      occurred_at: seed_time(days_from_today: -2, hour: 8),
      actor: billing,
      payload: { summary: "Overdue invoice recovery sequence started." }
    },
    {
      seed_key: "northline-recovery-stopped",
      subject: recovery_sequence_c,
      event_type: "recovery_sequence_stopped",
      occurred_at: seed_time(days_from_today: -9, hour: 15),
      actor: billing,
      payload: { summary: "Chargeback response sequence stopped after packet submission." }
    },
    {
      seed_key: "northline-testimonial-requested",
      subject: testimonial_request_a,
      event_type: "testimonial_requested",
      occurred_at: seed_time(days_from_today: -7, hour: 9),
      actor: scheduler,
      payload: { summary: "Testimonial request sent after completed gallery delivery." }
    },
    {
      seed_key: "northline-testimonial-received",
      subject: testimonial_a,
      event_type: "testimonial_received",
      occurred_at: seed_time(days_from_today: -6, hour: 12),
      actor: scheduler,
      payload: { summary: "Approved testimonial received from Harper Lane Homes." }
    },
    {
      seed_key: "northline-case-opened",
      subject: case_record_a,
      event_type: "case_opened",
      occurred_at: seed_time(days_from_today: -1, hour: 17),
      actor: owner,
      payload: { summary: "No-show dispute review case opened with supporting history." }
    },
    {
      seed_key: "northline-evidence-exported",
      subject: customer_b,
      event_type: "evidence_exported",
      occurred_at: seed_time(days_from_today: -1, hour: 18),
      actor: owner,
      payload: { summary: "Evidence packet prepared for the no-show review." }
    }
  ].each do |attributes|
    ensure_event!(workspace: primary_workspace, **attributes)
  end

  primary_ai_run = upsert_record!(
    primary_workspace.ai_runs,
    { input_fingerprint: "seed:northline-ai-triage-run" },
    actor: owner,
    trigger_mode: "manual",
    run_type: "triage",
    status: "completed",
    provider_key: "fake",
    provider_model: "dossier-fake-v1",
    prompt_version: "triage-v1",
    redaction_policy: "redacted",
    output_jsonb: { "suggestion_count" => 2, "auto_task_count" => 1 },
    usage_jsonb: {},
    metadata_jsonb: { "seed_key" => "northline-ai-triage-run" },
    started_at: seed_time(days_from_today: -1, hour: 8),
    completed_at: seed_time(days_from_today: -1, hour: 8, min: 5)
  )

  primary_ai_task = upsert_record!(
    primary_workspace.tasks,
    { title: "Review recovery plan for INV-1007", subject: invoice_g },
    assignee: billing,
    created_by: owner,
    description: "INV-1007 is overdue with no active recovery sequence. Decide the next internal step.",
    status: "open",
    priority: "high",
    source: "ai_auto",
    due_on: Date.current,
    metadata_jsonb: { detector_key: "invoice_without_recovery", ai_run_id: primary_ai_run.id }
  )

  primary_ai_suggestion = upsert_record!(
    primary_workspace.ai_suggestions,
    { dedupe_key: "seed:northline-ai-pending", status: "pending" },
    ai_run: primary_ai_run,
    subject: stripe_integration,
    suggestion_type: "task",
    confidence: 0.89,
    title: "Review Stripe webhook delivery failures",
    summary: "Recent Stripe webhook deliveries failed or were ignored and need operator review.",
    proposed_payload_jsonb: {
      "detector_key" => "integration_delivery_failure",
      "title" => "Review Stripe webhook delivery failures",
      "description" => "Inspect recent failed webhook deliveries and reconnect the provider if needed.",
      "priority" => "high",
      "subject_type" => "Integration",
      "subject_id" => stripe_integration.id
    }
  )

  ensure_event!(
    workspace: primary_workspace,
    seed_key: "northline-ai-signal",
    subject: stripe_integration,
    event_type: "ai_signal_detected",
    occurred_at: seed_time(days_from_today: -1, hour: 8, min: 2),
    actor: owner,
    channel: "ai",
    payload: {
      summary: "AI detected repeated Stripe webhook failures.",
      suggestion_id: primary_ai_suggestion.id,
      confidence: primary_ai_suggestion.confidence.to_f
    },
    metadata: { ai_run_id: primary_ai_run.id, ai_suggestion_id: primary_ai_suggestion.id }
  )

  ensure_event!(
    workspace: primary_workspace,
    seed_key: "northline-ai-task-created",
    subject: primary_ai_task,
    event_type: "ai_task_created",
    occurred_at: seed_time(days_from_today: -1, hour: 8, min: 3),
    actor: owner,
    channel: "ai",
    payload: {
      summary: "AI created a recovery review task for INV-1007.",
      task_id: primary_ai_task.id
    },
    metadata: { ai_run_id: primary_ai_run.id }
  )

  primary_ai_digest_run = upsert_record!(
    primary_workspace.ai_runs,
    { input_fingerprint: "seed:northline-ai-digest-run" },
    actor: owner,
    source: case_record_b,
    trigger_mode: "manual",
    run_type: "digest",
    status: "completed",
    provider_key: "fake",
    provider_model: "dossier-fake-v1",
    prompt_version: "digest-v1",
    redaction_policy: "redacted",
    output_jsonb: { "suggestion_count" => 1 },
    usage_jsonb: {},
    metadata_jsonb: { "seed_key" => "northline-ai-digest-run", "source_type" => "CaseRecord" },
    started_at: seed_time(days_from_today: -1, hour: 8, min: 20),
    completed_at: seed_time(days_from_today: -1, hour: 8, min: 22)
  )

  primary_ai_digest_suggestion = upsert_record!(
    primary_workspace.ai_suggestions,
    { dedupe_key: "seed:northline-ai-digest", status: "pending" },
    ai_run: primary_ai_digest_run,
    subject: case_record_b,
    suggestion_type: "digest",
    confidence: 0.78,
    title: "Review imported case record",
    summary: "Captured structured candidates from Chargeback response packet for operator review.",
    proposed_payload_jsonb: {
      "instructions" => "Extract structured operational candidates. Do not create customer-facing actions.",
      "detected_entities" => [ "task" ],
      "source_type" => "CaseRecord",
      "source_label" => case_record_b.title,
      "input_count" => 1
    }
  )

  ensure_event!(
    workspace: primary_workspace,
    seed_key: "northline-ai-digest-completed",
    subject: case_record_b,
    event_type: "ai_digest_completed",
    occurred_at: seed_time(days_from_today: -1, hour: 8, min: 22),
    actor: owner,
    channel: "ai",
    payload: {
      summary: "AI digest completed for Chargeback response packet.",
      suggestion_count: 1,
      suggestion_id: primary_ai_digest_suggestion.id
    },
    metadata: { ai_run_id: primary_ai_digest_run.id, ai_suggestion_id: primary_ai_digest_suggestion.id }
  )

  secondary_account = upsert_record!(
    Account,
    { slug: "fieldcraft-home-services" },
    name: "Fieldcraft Home Services",
    status: "trialing",
    onboarding_notes: "Second demo account to show cross-workspace scoping."
  )

  secondary_workspace = upsert_record!(
    secondary_account.workspaces,
    { slug: "fieldcraft-ops" },
    name: "Fieldcraft Ops",
    vertical: "home-services",
    time_zone: SEED_TIME_ZONE,
    status: "active"
  )

  secondary_roles = ensure_roles!(secondary_account)

  fieldcraft_owner = ensure_user!(
    email: "casey@fieldcraft.example.com",
    first_name: "Casey",
    last_name: "Fieldcraft",
    system_role: :member,
    password: DEFAULT_DEMO_PASSWORD,
    mfa_enabled_at: Time.current
  )

  ensure_membership!(
    user: fieldcraft_owner,
    account: secondary_account,
    workspace: secondary_workspace,
    role: secondary_roles.fetch(:owner),
    status: "active",
    last_active_at: 6.hours.ago
  )

  ensure_membership!(
    user: admin,
    account: secondary_account,
    workspace: secondary_workspace,
    role: secondary_roles.fetch(:operator),
    status: "active",
    last_active_at: 1.hour.ago
  )

  upsert_record!(
    InvoiceProfile,
    { workspace: secondary_workspace },
    company_name: "Fieldcraft Home Services",
    company_email: "billing@fieldcraft.demo",
    company_phone: "773-555-0170",
    company_address: "1122 W Fullerton Ave\nChicago, IL 60614",
    default_message: "Service confirmation details and billing terms are bundled below for the property manager.",
    default_terms: "Payment is due within 15 days. Scheduled service windows and follow-up requirements match the acknowledged job policies and service proof record.",
    field_definitions_jsonb: [
      { "label" => "Service address" },
      { "label" => "Unit access contact" }
    ]
  )

  fieldcraft_customer = upsert_record!(
    secondary_workspace.customers,
    { email: "service@elmstreet.example.com" },
    created_by: fieldcraft_owner,
    name: "Ariana West",
    company_name: "Elm Street Lofts",
    phone: "773-555-0121",
    time_zone: SEED_TIME_ZONE,
    status: "active",
    notes: "Recurring maintenance client with same-day proof expectations."
  )

  fieldcraft_job = upsert_record!(
    secondary_workspace.jobs,
    { reference_number: "FHS-2001" },
    customer: fieldcraft_customer,
    owner: fieldcraft_owner,
    title: "Quarterly service proof packet",
    status: "in_progress",
    scope_summary: "Inspection photos, service confirmation, and resident notice tracking.",
    subtotal_cents: 165_000,
    deposit_amount_cents: 0,
    starts_on: seed_date(days_from_today: -1),
    ends_on: seed_date(days_from_today: 20)
  )

  fieldcraft_appointment = upsert_record!(
    secondary_workspace.appointments,
    { job: fieldcraft_job, customer: fieldcraft_customer, location: "Elm Street Lofts" },
    assigned_user: fieldcraft_owner,
    starts_at: seed_time(days_from_today: 3, hour: 9),
    ends_at: seed_time(days_from_today: 3, hour: 11),
    status: "confirmed",
    confirmation_sent_at: seed_time(days_from_today: 0, hour: 10),
    confirmed_at: seed_time(days_from_today: 0, hour: 10, min: 30)
  )

  fieldcraft_invoice = upsert_record!(
    secondary_workspace.invoices,
    { number: "FHS-INV-2001" },
    customer: fieldcraft_customer,
    job: fieldcraft_job,
    summary: "Quarterly service proof packet",
    status: "issued",
    total_cents: 165_000,
    balance_cents: 165_000,
    custom_fields_jsonb: [
      { "label" => "Service address", "value" => "Elm Street Lofts" },
      { "label" => "Unit access contact", "value" => "Ariana West" }
    ],
    issued_at: seed_time(days_from_today: -1, hour: 15),
    due_on: seed_date(days_from_today: 9)
  )

  fieldcraft_recovery = upsert_record!(
    secondary_workspace.recovery_sequences,
    { sequence_type: "service_confirmation", subject: fieldcraft_job },
    status: "active",
    started_at: seed_time(days_from_today: -1, hour: 16),
    last_step_at: seed_time(days_from_today: -1, hour: 16),
    metadata_jsonb: { cadence: "day-before reminder", owner: fieldcraft_owner.email }
  )

  [
    {
      seed_key: "fieldcraft-inquiry",
      subject: fieldcraft_customer,
      event_type: "inquiry_received",
      occurred_at: seed_time(days_from_today: -2, hour: 9),
      actor: fieldcraft_owner,
      payload: { summary: "Elm Street Lofts requested the quarterly service proof workflow." }
    },
    {
      seed_key: "fieldcraft-quote",
      subject: fieldcraft_job,
      event_type: "quote_sent",
      occurred_at: seed_time(days_from_today: -2, hour: 12),
      actor: fieldcraft_owner,
      payload: { summary: "Fieldcraft sent the recurring proof packet estimate." }
    },
    {
      seed_key: "fieldcraft-invoice-generated",
      subject: fieldcraft_invoice,
      event_type: "invoice_generated",
      occurred_at: seed_time(days_from_today: -1, hour: 15),
      actor: fieldcraft_owner,
      payload: { summary: "FHS-INV-2001 generated with the property workflow fields." }
    },
    {
      seed_key: "fieldcraft-appointment-confirmed",
      subject: fieldcraft_appointment,
      event_type: "appointment_confirmed",
      occurred_at: seed_time(days_from_today: 0, hour: 10, min: 30),
      actor: fieldcraft_owner,
      payload: { summary: "Upcoming maintenance visit was confirmed." }
    },
    {
      seed_key: "fieldcraft-recovery-started",
      subject: fieldcraft_recovery,
      event_type: "recovery_sequence_started",
      occurred_at: seed_time(days_from_today: -1, hour: 16),
      actor: fieldcraft_owner,
      payload: { summary: "Service confirmation reminder sequence was started." }
    }
  ].each do |attributes|
    ensure_event!(workspace: secondary_workspace, **attributes)
  end
end

puts "Dossier demo seed complete."
puts "Admin login: admin@example.com / Password123!"
