#!/usr/bin/env python3

from __future__ import annotations

import sys
from pathlib import Path
from textwrap import dedent

ROOT = Path(__file__).resolve().parents[1]
PYDEPS = ROOT / "tmp/pydeps"
if str(PYDEPS) not in sys.path:
    sys.path.insert(0, str(PYDEPS))

from docx import Document
from docx.enum.text import WD_BREAK
from docx.shared import Pt


OUTPUT_DIR = ROOT / "output/doc"
TMP_DIR = ROOT / "tmp/docs"
OUTPUT_DOCX = OUTPUT_DIR / "dossier_competitive_assessment_2026-04-07.docx"
OUTPUT_MD = OUTPUT_DIR / "dossier_competitive_assessment_2026-04-07.md"


CATEGORIES = [
    ("client_intake_and_crm", "Client Intake / CRM", 0.08),
    ("scheduling_and_job_flow", "Scheduling / Job Flow", 0.08),
    ("estimates_approvals_contracts_and_policy_capture", "Estimates / Approvals / Policy", 0.14),
    ("invoicing_reminders_payments_and_collections", "Invoicing / Payments / Collections", 0.14),
    ("dispute_prevention_and_dispute_response", "Dispute Prevention / Response", 0.16),
    ("proof_capture_and_evidence_organization", "Proof Capture / Evidence", 0.16),
    ("automation_and_triggers", "Automation / Triggers", 0.08),
    ("customer_portal_self_serve_flows", "Portal / Self-Serve", 0.06),
    ("reporting_and_operator_visibility", "Reporting / Visibility", 0.04),
    ("team_permissions_and_security_posture", "Permissions / Security", 0.06),
]

FEATURE_INVENTORY = [
    {
        "module": "Core records",
        "feature_name": "Customers",
        "status": "implemented",
        "backend_presence": "Workspace-scoped model and full controller flow",
        "operator_ui_presence": "Index, show, new, edit, delete",
        "customer_ui_presence": "None",
        "end_to_end_usable": "Yes",
        "tests_present": "Yes",
        "repo_evidence": "app/controllers/customers_controller.rb; app/views/customers/_details.html.erb; spec/requests/customers_spec.rb",
        "notes": "Best current example of a complete workspace-scoped record flow."
    },
    {
        "module": "Core records",
        "feature_name": "Jobs",
        "status": "implemented",
        "backend_presence": "Workspace-scoped model and CRUD controller",
        "operator_ui_presence": "Index, show, new, edit, delete",
        "customer_ui_presence": "None",
        "end_to_end_usable": "Yes",
        "tests_present": "Partial",
        "repo_evidence": "app/controllers/jobs_controller.rb; app/views/jobs/_details.html.erb; spec/requests/workspace_authorization_spec.rb",
        "notes": "Usable for simple job tracking, but not yet linked to approvals, scope changes, or delivery proof."
    },
    {
        "module": "Core records",
        "feature_name": "Appointments",
        "status": "implemented",
        "backend_presence": "Workspace-scoped model, calendar loading, CRUD",
        "operator_ui_presence": "Calendar/index, show, new, edit, delete",
        "customer_ui_presence": "Indirect only via public links in other flows",
        "end_to_end_usable": "Yes",
        "tests_present": "Yes",
        "repo_evidence": "app/controllers/appointments_controller.rb; app/views/appointments/_page.html.erb; spec/requests/appointments_spec.rb",
        "notes": "Useful scheduling baseline, but confirmation and reminder events are still thin."
    },
    {
        "module": "Core records",
        "feature_name": "Invoices",
        "status": "partial",
        "backend_presence": "Workspace-scoped model, CRUD, custom fields, policy snapshots",
        "operator_ui_presence": "Index, show, new, edit, delete",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Yes",
        "repo_evidence": "app/controllers/invoices_controller.rb; app/models/invoice.rb; app/views/invoices/_details.html.erb; spec/models/invoice_spec.rb",
        "notes": "Strong document shell, but not a real invoice workflow because line items, send/remind states, collection, and portal flows are absent."
    },
    {
        "module": "Core records",
        "feature_name": "Payments",
        "status": "scaffolded",
        "backend_presence": "Model, associations, dashboard aggregation",
        "operator_ui_presence": "Read-only counts on invoice details",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "No",
        "repo_evidence": "app/models/payment.rb; app/controllers/invoices_controller.rb; app/views/invoices/_details.html.erb",
        "notes": "No create, collect, refund, reconcile, or import workflow."
    },
    {
        "module": "Core records",
        "feature_name": "Payment attempts",
        "status": "scaffolded",
        "backend_presence": "Model and invoice association",
        "operator_ui_presence": "Read-only counts and latest timestamp",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "No",
        "repo_evidence": "app/models/payment_attempt.rb; app/views/invoices/_details.html.erb",
        "notes": "No retry engine, provider webhook ingestion, or operator follow-through."
    },
    {
        "module": "Proof system",
        "feature_name": "Event ledger",
        "status": "partial",
        "backend_presence": "Workspace-scoped append-oriented event writer and taxonomy validation",
        "operator_ui_presence": "Timeline on dashboard and record detail pages",
        "customer_ui_presence": "Indirectly through public completion flows",
        "end_to_end_usable": "Partially",
        "tests_present": "Indirect",
        "repo_evidence": "app/models/event.rb; app/services/event_writer.rb; app/models/event_taxonomy.rb; app/views/shared/_timeline.html.erb",
        "notes": "Core idea is strong, but coverage is incomplete and evidence-grade immutability is not enforced."
    },
    {
        "module": "Proof system",
        "feature_name": "Audit entries",
        "status": "partial",
        "backend_presence": "AuditEntry writes on many controller actions",
        "operator_ui_presence": "None",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Indirect",
        "repo_evidence": "app/controllers/authenticated_controller.rb; db/schema.rb; spec/requests/workspace_authorization_spec.rb",
        "notes": "Useful raw record, but no operator-facing audit trail, retention control, or tamper-evidence story."
    },
    {
        "module": "Proof system",
        "feature_name": "Evidence packets",
        "status": "misaligned_with_positioning",
        "backend_presence": "Assembler service and printable view",
        "operator_ui_presence": "Customer evidence packet modal/page",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Yes",
        "repo_evidence": "app/services/evidence_packets/assembler.rb; app/controllers/evidence_packets_controller.rb; app/views/evidence_packets/_details.html.erb; spec/requests/record_details_spec.rb",
        "notes": "Packet is useful as a record summary, but it does not yet assemble a dispute-ready cross-record chronology or chain of custody."
    },
    {
        "module": "Proof system",
        "feature_name": "Attachments",
        "status": "scaffolded",
        "backend_presence": "Workspace-scoped polymorphic model",
        "operator_ui_presence": "None",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "No",
        "repo_evidence": "app/models/attachment.rb; db/schema.rb",
        "notes": "The product markets a proof vault, but general attachment ingestion and retrieval are absent."
    },
    {
        "module": "Proof system",
        "feature_name": "Messages",
        "status": "scaffolded",
        "backend_presence": "Model supports email, SMS, internal directions and statuses",
        "operator_ui_presence": "None",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "No",
        "repo_evidence": "app/models/message.rb; db/schema.rb",
        "notes": "No inbox, no outbound send, no import, and no thread retrieval in the operator experience."
    },
    {
        "module": "Protection system",
        "feature_name": "Policy templates",
        "status": "implemented",
        "backend_presence": "Workspace-scoped CRUD, PDF attachment support, version field",
        "operator_ui_presence": "Index, show, new, edit, delete, request signature",
        "customer_ui_presence": "Indirect via public action link",
        "end_to_end_usable": "Yes",
        "tests_present": "Yes",
        "repo_evidence": "app/controllers/settings/policies_controller.rb; app/models/policy_template.rb; spec/requests/policies_management_spec.rb",
        "notes": "One of the better-built flows today; still needs bundles and lifecycle controls for beta."
    },
    {
        "module": "Protection system",
        "feature_name": "Policy acknowledgments",
        "status": "partial",
        "backend_presence": "Snapshotting, signer fields, attachment carry-forward",
        "operator_ui_presence": "Recent acknowledgment history on policy pages",
        "customer_ui_presence": "Public sign flow",
        "end_to_end_usable": "Partially",
        "tests_present": "Yes",
        "repo_evidence": "app/models/policy_acknowledgment.rb; app/controllers/settings/policies_controller.rb; app/views/action_links/show.html.erb; spec/requests/action_links_spec.rb",
        "notes": "Core acceptance capture exists, but decline, resend, revoke, bundle, and required-policy rules are missing."
    },
    {
        "module": "Protection system",
        "feature_name": "Action links",
        "status": "partial",
        "backend_presence": "Secure token, expiry, subject polymorphism, completion writer",
        "operator_ui_presence": "Generated from policy settings only",
        "customer_ui_presence": "Public link completion page",
        "end_to_end_usable": "Partially",
        "tests_present": "Yes",
        "repo_evidence": "app/models/action_link.rb; app/controllers/action_links_controller.rb; app/services/action_links/completer.rb; spec/models/public_token_security_spec.rb",
        "notes": "Useful primitive, but lacks an operator control plane for resend, revoke, and access review."
    },
    {
        "module": "Protection system",
        "feature_name": "Invoice policy snapshots",
        "status": "partial",
        "backend_presence": "Automatic snapshot sync from acknowledged policies",
        "operator_ui_presence": "Shown on invoice detail view",
        "customer_ui_presence": "None",
        "end_to_end_usable": "Partially",
        "tests_present": "Yes",
        "repo_evidence": "app/models/invoice.rb; app/views/invoices/_details.html.erb; spec/models/invoice_spec.rb",
        "notes": "Good differentiator, but invoice state and policy enforcement are not yet connected to collection or dispute workflows."
    },
    {
        "module": "Recovery and disputes",
        "feature_name": "Recovery sequences",
        "status": "scaffolded",
        "backend_presence": "Model, index/show/edit/update, metadata panel",
        "operator_ui_presence": "Queue and detail views",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Yes, but failing suite includes recovery modal",
        "repo_evidence": "app/controllers/recovery_sequences_controller.rb; app/models/recovery_sequence.rb; app/views/recovery_sequences/_details.html.erb; spec/system/recovery_sequence_modals_spec.rb",
        "notes": "Looks like a queue, but there is no create path, cadence execution, reminder send, or stop/start engine."
    },
    {
        "module": "Recovery and disputes",
        "feature_name": "Case records",
        "status": "partial",
        "backend_presence": "Model, show/edit/update/delete, linked tasks",
        "operator_ui_presence": "Index, show, edit, delete",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Yes",
        "repo_evidence": "app/controllers/case_records_controller.rb; app/models/case_record.rb; app/views/case_records/_details.html.erb; spec/requests/record_details_spec.rb",
        "notes": "There is no new/create intake route, no deadlines, no evidence checklist, and no outcome model."
    },
    {
        "module": "Recovery and disputes",
        "feature_name": "Case tasks",
        "status": "scaffolded",
        "backend_presence": "Model and case association",
        "operator_ui_presence": "Read-only task list inside case detail",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Indirect",
        "repo_evidence": "app/models/case_task.rb; app/views/case_records/_details.html.erb",
        "notes": "Tasks exist only as data and seeded examples; no create or assignment workflow is available."
    },
    {
        "module": "Growth and trust",
        "feature_name": "Testimonial requests",
        "status": "partial",
        "backend_presence": "Model, tokenized public submission, show/edit/update/delete",
        "operator_ui_presence": "Show, edit, update, delete only",
        "customer_ui_presence": "Public testimonial submission page",
        "end_to_end_usable": "No",
        "tests_present": "Yes",
        "repo_evidence": "app/controllers/testimonial_requests_controller.rb; app/controllers/testimonial_submissions_controller.rb; app/models/testimonial_request.rb; spec/requests/testimonial_submissions_spec.rb",
        "notes": "Request follow-through works once a request exists, but operators cannot create requests in-product."
    },
    {
        "module": "Growth and trust",
        "feature_name": "Testimonial vault",
        "status": "partial",
        "backend_presence": "Model and authenticated review/update/delete flow",
        "operator_ui_presence": "Index, show, edit, delete",
        "customer_ui_presence": "Indirect through request submission",
        "end_to_end_usable": "Partially",
        "tests_present": "Yes",
        "repo_evidence": "app/controllers/testimonials_controller.rb; app/views/testimonials/index.html.erb; spec/requests/record_details_spec.rb",
        "notes": "Vault is usable as a list, but acquisition, permissioning, and marketing reuse are still shallow."
    },
    {
        "module": "Admin and security",
        "feature_name": "Accounts and workspaces",
        "status": "implemented",
        "backend_presence": "Multi-tenant account/workspace model and self-serve provisioning",
        "operator_ui_presence": "Implicit via authentication and workspace slug routing",
        "customer_ui_presence": "None",
        "end_to_end_usable": "Yes",
        "tests_present": "Yes",
        "repo_evidence": "app/services/onboarding/provision_workspace.rb; app/models/workspace.rb; spec/requests/authentication_spec.rb",
        "notes": "Good tenant skeleton, but still dependent on app-layer scoping rather than stronger isolation controls."
    },
    {
        "module": "Admin and security",
        "feature_name": "Roles",
        "status": "partial",
        "backend_presence": "Role model with permissions_jsonb and onboarding templates",
        "operator_ui_presence": "None",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Indirect",
        "repo_evidence": "app/models/role.rb; app/services/onboarding/provision_workspace.rb; app/controllers/authenticated_controller.rb",
        "notes": "Only owner/operator are seeded; there is no role management UI, no platform-admin split, and no record-level permissions."
    },
    {
        "module": "Admin and security",
        "feature_name": "Memberships",
        "status": "partial",
        "backend_presence": "Membership scoping, active membership selection, session storage",
        "operator_ui_presence": "None",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Indirect",
        "repo_evidence": "app/models/membership.rb; app/controllers/authenticated_controller.rb; spec/requests/authentication_spec.rb",
        "notes": "Memberships exist, but there is no invite, suspension review, or admin management workflow."
    },
    {
        "module": "Admin and security",
        "feature_name": "Public links",
        "status": "partial",
        "backend_presence": "Secure token generation and expiry checks",
        "operator_ui_presence": "Generated for policy signatures and testimonial requests",
        "customer_ui_presence": "Public token pages",
        "end_to_end_usable": "Partially",
        "tests_present": "Yes",
        "repo_evidence": "app/models/action_link.rb; app/models/testimonial_request.rb; spec/models/public_token_security_spec.rb",
        "notes": "Good MVP token primitive, but no hashed storage, rate limiting, link inventory view, or full revocation controls."
    },
    {
        "module": "Admin and security",
        "feature_name": "Ops and admin surfaces",
        "status": "misaligned_with_positioning",
        "backend_presence": "Sidekiq UI mount and integration readiness page",
        "operator_ui_presence": "Yes",
        "customer_ui_presence": "None",
        "end_to_end_usable": "No",
        "tests_present": "Partial",
        "repo_evidence": "config/routes.rb; app/controllers/users/registrations_controller.rb; app/models/user.rb; app/views/settings/integrations/index.html.erb",
        "notes": "Critical platform/admin boundary issue: self-serve tenant owners also satisfy the current Sidekiq access predicate."
    },
]

REPO_EVIDENCE = [
    ["docs/PRD.md", "doc", "PRD", "Positions Dossier around evidence export, payment recovery, and policy workflows.", "implemented", 0.95],
    ["app/controllers/home_controller.rb", "controller", "HomeController", "Markets Dossier as proof, policy, and payment defense despite thinner product depth.", "misaligned_with_positioning", 0.98],
    ["app/controllers/customers_controller.rb", "controller", "CustomersController", "Full CRUD with workspace scoping and event write on create.", "implemented", 0.98],
    ["spec/requests/customers_spec.rb", "spec", "Customers request spec", "Verifies customer create, show, update, and destroy behavior.", "implemented", 0.92],
    ["app/controllers/jobs_controller.rb", "controller", "JobsController", "Full CRUD and customer linkage for jobs.", "implemented", 0.95],
    ["app/controllers/appointments_controller.rb", "controller", "AppointmentsController", "Calendar loading and CRUD flow for appointments.", "implemented", 0.96],
    ["spec/requests/appointments_spec.rb", "spec", "Appointments request spec", "Covers appointment requests and calendar behavior.", "implemented", 0.90],
    ["app/controllers/invoices_controller.rb", "controller", "InvoicesController", "Invoice CRUD with policy snapshot sync but no send or collection workflow.", "partial", 0.99],
    ["app/models/invoice.rb", "model", "Invoice", "Shows number assignment and policy snapshot behavior without line item or send-state models.", "partial", 0.99],
    ["app/models/payment.rb", "model", "Payment", "Payment record exists without collection, reconciliation, or refund workflow.", "scaffolded", 0.97],
    ["app/models/payment_attempt.rb", "model", "PaymentAttempt", "Attempt record exists without retry engine or provider ingestion.", "scaffolded", 0.97],
    ["app/services/evidence_packets/assembler.rb", "service", "EvidencePackets::Assembler", "Builds a customer summary packet but only includes customer-subject events.", "misaligned_with_positioning", 0.99],
    ["app/models/attachment.rb", "model", "Attachment", "Polymorphic proof model exists with no UI or retrieval workflow.", "scaffolded", 0.99],
    ["app/models/message.rb", "model", "Message", "Communication model exists with no operator inbox or send/import flow.", "scaffolded", 0.99],
    ["app/controllers/settings/policies_controller.rb", "controller", "PoliciesController", "Policy CRUD and signature request flow are genuinely usable today.", "implemented", 0.98],
    ["app/models/policy_template.rb", "model", "PolicyTemplate", "Supports PDF source documents and content modes.", "implemented", 0.96],
    ["app/models/policy_acknowledgment.rb", "model", "PolicyAcknowledgment", "Carries signer metadata and policy snapshot but has a narrow lifecycle.", "partial", 0.97],
    ["app/controllers/action_links_controller.rb", "controller", "ActionLinksController", "Public sign and complete flow exists, but operator controls are shallow.", "partial", 0.97],
    ["app/services/action_links/completer.rb", "service", "ActionLinks::Completer", "Writes completion events and signer details for supported actions.", "partial", 0.95],
    ["app/controllers/recovery_sequences_controller.rb", "controller", "RecoverySequencesController", "Queue is editable but cannot be created or executed from the product.", "scaffolded", 0.99],
    ["app/models/recovery_sequence.rb", "model", "RecoverySequence", "Status-only model without automation behavior.", "scaffolded", 0.98],
    ["app/controllers/case_records_controller.rb", "controller", "CaseRecordsController", "Cases can be viewed and edited but not created in-product.", "partial", 0.99],
    ["app/models/case_task.rb", "model", "CaseTask", "Task data model exists but no create or assignment UI is present.", "scaffolded", 0.98],
    ["app/controllers/testimonial_requests_controller.rb", "controller", "TestimonialRequestsController", "Request maintenance exists without operator-side request creation.", "partial", 0.98],
    ["app/controllers/testimonial_submissions_controller.rb", "controller", "TestimonialSubmissionsController", "Public submission flow is real and writes testimonial events.", "partial", 0.95],
    ["app/controllers/settings/integrations_controller.rb", "controller", "IntegrationsController", "Integration screen is readiness-only and clearly non-operational.", "scaffolded", 0.98],
    ["config/routes.rb", "routing", "Route map", "Confirms missing new/create routes for cases, recovery sequences, and testimonial requests; mounts Sidekiq for owner/admin users.", "misaligned_with_positioning", 1.0],
    ["app/controllers/users/registrations_controller.rb", "controller", "RegistrationsController", "Self-serve signup assigns every new user system_role owner.", "misaligned_with_positioning", 1.0],
    ["app/services/onboarding/provision_workspace.rb", "service", "Onboarding::ProvisionWorkspace", "Creates only owner/operator roles and auto-activates owner membership.", "partial", 0.99],
    ["app/models/user.rb", "model", "User", "Global system_role is used for both tenant and ops-style privileges.", "misaligned_with_positioning", 1.0],
    ["app/controllers/authenticated_controller.rb", "controller", "AuthenticatedController", "App-wide workspace scoping is controller-based and permission checks are boolean, not record-aware.", "partial", 0.99],
    ["config/initializers/session_store.rb", "config", "Session store", "Hardened basics are present, but no MFA, session review, or stricter tenant controls exist.", "partial", 0.94],
    ["config/initializers/content_security_policy.rb", "config", "CSP", "Reasonable CSP baseline is present and covered by tests.", "implemented", 0.92],
    ["spec/models/public_token_security_spec.rb", "spec", "Public token security", "Confirms generated public tokens are present and non-trivial in length.", "implemented", 0.92],
    ["spec/requests/security_headers_spec.rb", "spec", "Security headers", "Confirms CSP header is sent.", "implemented", 0.90],
    ["spec/system/recovery_sequence_modals_spec.rb", "spec", "Recovery sequence modal system spec", "Current failing example means the suite is not green.", "partial", 1.0],
]

TOP_10_GAPS = [
    "There is no end-to-end dispute case workflow. Cases can be viewed and edited, but operators cannot open a case, define deadlines, gather required evidence, or track outcomes in-product.",
    "Invoice handling stops at record creation. The app can generate an invoice shell, but it cannot send, remind, collect, retry, or explain the invoice state in a customer-safe way.",
    "The proof-vault promise is not delivered. General attachments and messages exist as models, but operators cannot capture or retrieve them as part of a usable evidence workflow.",
    "Evidence export is not yet dispute-grade. The packet is a printable customer summary, not a linked cross-record chronology with manifest, provenance, and chain-of-custody controls.",
    "Payments and payment attempts are non-operational scaffolds. They inform the UI visually but do not support a revenue workflow.",
    "Recovery queue is presentation without execution. Recovery sequences have statuses and metadata, but no creation, cadence, trigger, or stop/start engine.",
    "Policy workflows are good enough to demonstrate the wedge but not yet good enough to sell it. Bundles, required-policy rules, lifecycle controls, and richer signer evidence are missing.",
    "Admin and tenant boundaries are unsafe for paid beta. Tenant signups become system owners, and system owners can currently reach the Sidekiq UI.",
    "The event/audit model is promising but not yet evidence-grade. Hashing exists, but chain integrity, attachment hashing, actor completeness, and immutable storage strategy are missing.",
    "Onboarding to time-to-value is too manual. There are no imports, starter templates, or vertical bundles strong enough to justify paid beta for a busy service SMB."
]

WORKFLOW_BREAKDOWNS = [
    {
        "workflow": "No-show or deposit dispute",
        "current_state": "Policies can be signed and an invoice can carry policy snapshots, but there is no case intake, no appointment-specific dispute checklist, no evidence manifest, and no dispute outcome model.",
        "why_it_matters": "This is one of the cleanest target use cases for Dossier's wedge. Today the product stores fragments of the story, but not the full story an operator needs under pressure."
    },
    {
        "workflow": "Overdue invoice recovery",
        "current_state": "Invoices display balances and logged attempts, and recovery sequences can be viewed, but there is no send/remind/retry engine, no customer payment path, and no linked operator follow-through.",
        "why_it_matters": "Paid customers will expect Dossier to reduce collection friction, not just describe that friction after the fact."
    },
    {
        "workflow": "Scope change or service completion proof",
        "current_state": "Jobs and appointments are usable, and policy templates exist, but there is no dedicated approval artifact flow for scope changes, delivery proof, or structured file capture.",
        "why_it_matters": "Operators need to prove the work changed and the customer accepted that change before the invoice fight starts."
    },
    {
        "workflow": "Trust asset capture after delivery",
        "current_state": "Testimonials can be stored and public submissions work, but there is no operator-side request creation flow and no tight integration with completed jobs or recovery-resistant proof.",
        "why_it_matters": "This is not a beta blocker, but it shows the same pattern: valuable records exist without a complete operator workflow."
    },
]

CORE_QUESTION_ANSWERS = {
    "immediate_roi_workflows": [
        "Open a dispute/no-show/refund case and instantly see the linked invoice, signed policy, appointment history, payment attempts, and operator timeline.",
        "Send and manage invoices with clear draft/sent/viewed/due/reminded/overdue/disputed states instead of a static invoice record.",
        "Capture and retrieve signer proof, files, and message evidence without manually stitching together screenshots and notes."
    ],
    "promised_but_unsupported": [
        "Proof-vault retrieval across attachments and messages",
        "Billing-and-recovery execution with reminders, retries, and payment actions",
        "Dispute-ready evidence export with chronology, manifest, and chain of custody",
        "Operationally complete recovery queues and case workflows"
    ],
    "blocks_paying_today": [
        "Critical admin-boundary flaw around /ops/sidekiq and default global owner assignment",
        "No end-to-end case intake or dispute workflow",
        "No real invoice send/remind/collect flow",
        "No usable proof ingestion and retrieval flow"
    ],
    "tolerable_for_beta": [
        "Advanced dispatch optimization and route planning",
        "Broad integration marketplace depth",
        "General-ledger accounting replacement",
        "Inventory, payroll, and ERP breadth"
    ],
    "launch_blocking": [
        "Unsafe platform-admin versus tenant-role separation",
        "Missing privileged-user MFA and public-link governance",
        "Missing case intake plus linked dispute context",
        "Missing invoice-state workflow and payment action",
        "Missing evidence-grade export and integrity controls"
    ],
    "continuity_breaks": [
        "The customer/job/appointment timeline is usable, but policy, invoice, payment, and case context do not resolve into one operator story.",
        "Policy acknowledgments can be captured, but they do not trigger or govern invoice, reminder, or dispute workflows.",
        "Payment and payment-attempt records exist, but they do not drive reminders, retries, or case escalation.",
        "Evidence packets summarize records, but they do not unify the cross-record chronology an operator needs under pressure."
    ],
}

COMPETITORS = {
    "Dossier": {
        "classification": "Direct wedge attempt, but not yet beta-ready",
        "scores": {
            "client_intake_and_crm": 2,
            "scheduling_and_job_flow": 2,
            "estimates_approvals_contracts_and_policy_capture": 2,
            "invoicing_reminders_payments_and_collections": 1,
            "dispute_prevention_and_dispute_response": 1,
            "proof_capture_and_evidence_organization": 2,
            "automation_and_triggers": 1,
            "customer_portal_self_serve_flows": 1,
            "reporting_and_operator_visibility": 1,
            "team_permissions_and_security_posture": 1,
        },
        "positioning": "Only product in the set explicitly aimed at proof, policy, and payment defense for service SMBs, but current execution stops before the painful workflows become usable."
    },
    "Jobber": {
        "classification": "Direct competitor now",
        "scores": {
            "client_intake_and_crm": 4,
            "scheduling_and_job_flow": 4,
            "estimates_approvals_contracts_and_policy_capture": 4,
            "invoicing_reminders_payments_and_collections": 4,
            "dispute_prevention_and_dispute_response": 1,
            "proof_capture_and_evidence_organization": 2,
            "automation_and_triggers": 4,
            "customer_portal_self_serve_flows": 4,
            "reporting_and_operator_visibility": 3,
            "team_permissions_and_security_posture": 3,
        },
        "positioning": "Very strong service-ops baseline with client hub, online booking, payments, reminders, and flexible permissions; weak on dedicated dispute/evidence workflows."
    },
    "Housecall Pro": {
        "classification": "Direct competitor now",
        "scores": {
            "client_intake_and_crm": 4,
            "scheduling_and_job_flow": 4,
            "estimates_approvals_contracts_and_policy_capture": 4,
            "invoicing_reminders_payments_and_collections": 5,
            "dispute_prevention_and_dispute_response": 1,
            "proof_capture_and_evidence_organization": 2,
            "automation_and_triggers": 4,
            "customer_portal_self_serve_flows": 4,
            "reporting_and_operator_visibility": 4,
            "team_permissions_and_security_posture": 3,
        },
        "positioning": "The strongest small-team packaged alternative for home-service workflows, but still not built around evidence-grade dispute response."
    },
    "Workiz": {
        "classification": "Direct competitor now",
        "scores": {
            "client_intake_and_crm": 4,
            "scheduling_and_job_flow": 4,
            "estimates_approvals_contracts_and_policy_capture": 3,
            "invoicing_reminders_payments_and_collections": 4,
            "dispute_prevention_and_dispute_response": 1,
            "proof_capture_and_evidence_organization": 1,
            "automation_and_triggers": 4,
            "customer_portal_self_serve_flows": 2,
            "reporting_and_operator_visibility": 3,
            "team_permissions_and_security_posture": 3,
        },
        "positioning": "Strong dispatching and automations for service teams, but lighter on portal depth and proof/evidence differentiation."
    },
    "HoneyBook": {
        "classification": "Adjacent but strong in approvals and client experience",
        "scores": {
            "client_intake_and_crm": 3,
            "scheduling_and_job_flow": 2,
            "estimates_approvals_contracts_and_policy_capture": 5,
            "invoicing_reminders_payments_and_collections": 4,
            "dispute_prevention_and_dispute_response": 2,
            "proof_capture_and_evidence_organization": 2,
            "automation_and_triggers": 4,
            "customer_portal_self_serve_flows": 4,
            "reporting_and_operator_visibility": 2,
            "team_permissions_and_security_posture": 3,
        },
        "positioning": "Very strong on proposals, contracts, client portal, and automation for service-style independents; not built for operational recovery queues or dispute packets."
    },
    "QuickBooks": {
        "classification": "Adjacent because of billing gravity",
        "scores": {
            "client_intake_and_crm": 2,
            "scheduling_and_job_flow": 0,
            "estimates_approvals_contracts_and_policy_capture": 3,
            "invoicing_reminders_payments_and_collections": 5,
            "dispute_prevention_and_dispute_response": 2,
            "proof_capture_and_evidence_organization": 1,
            "automation_and_triggers": 3,
            "customer_portal_self_serve_flows": 2,
            "reporting_and_operator_visibility": 4,
            "team_permissions_and_security_posture": 4,
        },
        "positioning": "Billing and reporting heavyweight; it matters because many SMBs already trust it for money, not because it owns the proof/policy wedge."
    },
    "Stripe Radar": {
        "classification": "Adjacent but stronger in the exact dispute-prevention subproblem",
        "scores": {
            "client_intake_and_crm": 0,
            "scheduling_and_job_flow": 0,
            "estimates_approvals_contracts_and_policy_capture": 0,
            "invoicing_reminders_payments_and_collections": 1,
            "dispute_prevention_and_dispute_response": 4,
            "proof_capture_and_evidence_organization": 3,
            "automation_and_triggers": 5,
            "customer_portal_self_serve_flows": 0,
            "reporting_and_operator_visibility": 3,
            "team_permissions_and_security_posture": 5,
        },
        "positioning": "Not a Dossier replacement, but a serious benchmark for automated fraud and dispute prevention."
    },
    "Stripe Smart Disputes": {
        "classification": "Adjacent but stronger in the exact dispute-response subproblem",
        "scores": {
            "client_intake_and_crm": 0,
            "scheduling_and_job_flow": 0,
            "estimates_approvals_contracts_and_policy_capture": 0,
            "invoicing_reminders_payments_and_collections": 1,
            "dispute_prevention_and_dispute_response": 5,
            "proof_capture_and_evidence_organization": 4,
            "automation_and_triggers": 4,
            "customer_portal_self_serve_flows": 0,
            "reporting_and_operator_visibility": 2,
            "team_permissions_and_security_posture": 5,
        },
        "positioning": "Not a service-ops suite, but it currently does the automated dispute response piece far better than Dossier."
    },
    "ServiceTitan": {
        "classification": "Stronger now because of breadth and operational maturity",
        "scores": {
            "client_intake_and_crm": 5,
            "scheduling_and_job_flow": 5,
            "estimates_approvals_contracts_and_policy_capture": 4,
            "invoicing_reminders_payments_and_collections": 5,
            "dispute_prevention_and_dispute_response": 2,
            "proof_capture_and_evidence_organization": 3,
            "automation_and_triggers": 4,
            "customer_portal_self_serve_flows": 4,
            "reporting_and_operator_visibility": 5,
            "team_permissions_and_security_posture": 4,
        },
        "positioning": "Operational giant for the trades. It wins on dispatch, reporting, and breadth, but that is precisely why Dossier should not chase it feature-for-feature."
    },
}

COMPETITOR_FINDINGS = [
    "The direct competitive pressure today comes from Jobber, Housecall Pro, and Workiz because they already solve more of the day-to-day service workflow than Dossier does.",
    "HoneyBook is an adjacent but important benchmark because it proves service SMBs will pay for smooth approvals, contracts, client portal, and automation when the workflow feels complete.",
    "QuickBooks owns money credibility, not the service-ops wedge. Dossier should integrate toward that gravity, not try to replace it.",
    "Stripe Radar and Smart Disputes are not horizontal competitors, but they are the clearest proof that automated dispute prevention and response can be productized with much higher rigor than Dossier currently offers.",
    "ServiceTitan is broader, deeper, and safer at scale, but it is not the right product to imitate. The winning move is not to become smaller ServiceTitan; it is to become the best proof-and-protection layer for the smaller operators ServiceTitan often overshoots."
]

WIN_AND_AVOID = {
    "where_to_win": [
        "Make the invoice, policy, job, appointment, payment, and dispute story readable in one place.",
        "Deliver a genuinely useful evidence packet that feels bank-ready or client-ready without operator cleanup.",
        "Own policy-to-payment continuity for deposits, no-shows, cancellations, scope changes, and service completion disputes.",
        "Be faster to value than broad field-service suites through imports, templates, and operator-friendly defaults.",
        "Make trust and proof operational, not decorative: signer evidence, reminders, event coverage, attachment hashing, and audit trails."
    ],
    "where_not_to_compete": [
        "Do not chase advanced dispatch optimization, route planning, fleet, or workforce management.",
        "Do not replace QuickBooks or build general-ledger depth in the beta window.",
        "Do not become a generalized messaging suite or call center platform.",
        "Do not broaden into inventory, payroll, or ERP-style modules before the wedge is complete."
    ],
}

SECURITY_FINDINGS = [
    {
        "severity": "P0",
        "title": "Tenant owners can reach the Sidekiq UI",
        "finding": "The Sidekiq web UI is mounted for any signed-in user whose global system_role is owner or admin. Self-serve signup provisions new tenant users as owner, so a tenant owner satisfies the current predicate for /ops/sidekiq.",
        "impact": "Platform-admin functionality is exposed to tenant users, breaking the most important admin boundary in a multi-tenant SaaS.",
        "evidence": "config/routes.rb; app/controllers/users/registrations_controller.rb; app/models/user.rb",
        "recommended_fix": "Create a separate platform admin concept, remove tenant roles from ops routing, and explicitly gate /ops/sidekiq to internal platform administrators only."
    },
    {
        "severity": "P0",
        "title": "Global system_role conflates tenant privilege and platform privilege",
        "finding": "User.system_role is used globally while tenant permissions are also handled through Membership and Role. Signup sets system_role owner by default for every new self-serve tenant.",
        "impact": "Privilege semantics are ambiguous and vulnerable to future access-control mistakes far beyond Sidekiq.",
        "evidence": "app/models/user.rb; app/controllers/users/registrations_controller.rb; app/services/onboarding/provision_workspace.rb",
        "recommended_fix": "Reserve global roles for internal operators only, move tenant authority entirely into membership-scoped roles, and add explicit invite/admin flows."
    },
    {
        "severity": "P1",
        "title": "Public link controls are too light for evidence-grade workflows",
        "finding": "Tokens are securely generated and expiry exists, but token values are stored in plaintext, link access is not rate-limited in-app, and operators lack a usable inventory of active, viewed, expired, and revoked links.",
        "impact": "This weakens link governance and makes public-link incidents harder to investigate and contain.",
        "evidence": "app/models/action_link.rb; app/controllers/action_links_controller.rb; app/models/testimonial_request.rb",
        "recommended_fix": "Store hashed lookup tokens, add throttling and anomaly logging, expose operator link inventory, and support revoke/resend/rotate controls."
    },
    {
        "severity": "P1",
        "title": "Event and evidence integrity are not strong enough for Dossier's stated wedge",
        "finding": "Events carry a SHA-256 digest but not a prior-event chain, not a full provenance envelope, and not attachment-level integrity data. Evidence packets also lack manifest and chain-of-custody metadata.",
        "impact": "Dossier can claim append-oriented history, but not a high-confidence evidentiary story suitable for strict disputes or regulated review.",
        "evidence": "app/services/event_writer.rb; app/models/event.rb; app/services/evidence_packets/assembler.rb",
        "recommended_fix": "Add a chained immutable event strategy, attachment digests, export manifests, actor provenance fields, and explicit edit/delete audit events."
    },
    {
        "severity": "P1",
        "title": "Authorization is workspace-scoped but not resource-aware",
        "finding": "Controllers consistently scope through current_workspace, which is good, but authorization is driven by coarse permission booleans rather than record-aware policies or scoped queries.",
        "impact": "The app is serviceable for MVP, but it will be brittle as the record model and user types become more complex.",
        "evidence": "app/controllers/authenticated_controller.rb; app/policies/application_policy.rb; spec/requests/workspace_authorization_spec.rb",
        "recommended_fix": "Introduce resource-aware policy objects/scopes and define least-privilege access patterns per workflow."
    },
    {
        "severity": "P1",
        "title": "Authentication posture lacks paid-beta controls",
        "finding": "Devise uses database auth with recoverable/rememberable/validatable, but there is no MFA requirement, no timeoutable/lockable usage, and no session/device review surface.",
        "impact": "A compromised operator account could expose high-value customer, invoice, and proof records with limited compensating controls.",
        "evidence": "app/models/user.rb; config/initializers/session_store.rb; spec/config/security_configuration_spec.rb",
        "recommended_fix": "Require MFA for owners/admin staff, add session visibility and forced logout controls, and review lockout/timeout posture."
    },
    {
        "severity": "P1",
        "title": "Role and membership administration are operationally incomplete",
        "finding": "Only owner/operator are provisioned by default, and there is no UI for custom roles, invites, approval, or delegated admin boundaries.",
        "impact": "Customers with small teams cannot safely delegate financial, policy, or evidence work without either overgranting or avoiding the product.",
        "evidence": "app/services/onboarding/provision_workspace.rb; app/models/membership.rb; app/models/role.rb",
        "recommended_fix": "Ship invite flows, custom roles, prebuilt least-privilege templates, and role-change audit trails."
    },
    {
        "severity": "P1",
        "title": "Webhook and integration security are not ready for production use",
        "finding": "Integrations and webhook deliveries exist mostly as scaffolds. There is no visible signature verification, secret management pattern, or operator review flow.",
        "impact": "Provider integrations cannot be trusted as a core beta workflow until validation, replay protection, and observability exist.",
        "evidence": "app/models/integration.rb; app/models/webhook_delivery.rb; app/views/settings/integrations/index.html.erb",
        "recommended_fix": "Implement encrypted credentials, provider signature verification, replay protection, and delivery review tooling before enabling real integrations."
    },
    {
        "severity": "P2",
        "title": "Audit entries are not operator-visible",
        "finding": "Audit entries are written in many flows, but the product provides no admin-facing audit review UI and no retention configuration.",
        "impact": "The data is helpful for engineers and support, but not yet useful to customers who need operational accountability.",
        "evidence": "app/controllers/authenticated_controller.rb; db/schema.rb",
        "recommended_fix": "Expose filterable audit views and define retention/export policy before enterprise-facing claims."
    },
]

SCALABLE_CONTROL_MODEL = [
    "Use global roles only for internal platform staff. Tenant authority should live entirely in workspace memberships and membership-scoped roles.",
    "Treat every sensitive workflow as least-privilege by default: billing, policy administration, case management, exports, and team management should be separately grantable.",
    "Adopt resource-aware authorization scopes so access is evaluated against the record, workspace, and action, not only coarse module permissions.",
    "Make the event ledger append-only in practice with explicit edit/delete audit events, actor provenance, and integrity metadata for exported evidence.",
    "Harden public entry points with hashed tokens, revocation, throttling, access logging, and operator-visible inventories for active links."
]

ADMIN_BOUNDARY_MODEL = [
    "Platform admin: internal-only role that can access ops surfaces, background-job tooling, support tooling, and platform-wide diagnostics.",
    "Workspace owner: highest tenant role for billing, team administration, policies, and disputes inside one workspace only.",
    "Workspace manager or operator: delegated tenant roles with explicit least-privilege bundles for invoicing, policies, cases, and proof management.",
    "Public actor: token-bound customer access limited to the specific invoice, policy, request, or portal artifact intended by the link."
]

BETA_LAUNCH_BLOCKERS = [
    "Remove tenant access to /ops/sidekiq and any similar ops/admin surfaces.",
    "Replace default global owner signup behavior with membership-scoped tenant roles.",
    "Require MFA and session governance for privileged users.",
    "Ship case intake plus linked dispute context.",
    "Ship invoice send/remind/payment-state workflow and at least one customer payment action.",
    "Ship evidence-grade export with stronger provenance and integrity metadata."
]

PRICING_DIRECTION = {
    "workspace_based_pricing": "Strong fit for the beta because the product value is felt at the workspace level and avoids punishing collaboration.",
    "workflow_volume_pricing": "Useful later for overages, but risky as the primary beta model because customers will resent being charged more when payment pain rises.",
    "seat_plus_workspace_hybrid": "Best long-term structure if the base remains workspace-led and seats stay bundled up to a sensible threshold.",
    "recommendation": "Use a workspace-based beta package with included seats and workflow guardrails, then add seat overages only for larger teams. Do not lead with pure per-seat pricing.",
}

PAID_BETA = {
    "success_definition": [
        "An operator can open a case from an invoice, job, appointment, or customer record and see the full policy/payment/work history in one view.",
        "An invoice can move through clear operator-visible states: drafted, sent, viewed, due, reminded, partially paid, overdue, disputed, resolved, or written off.",
        "Policy acknowledgments can be required, tracked, retrieved, and attached to the invoice and case narrative without manual stitching.",
        "The evidence packet exported from Dossier is strong enough that an owner would actually send it to a customer, bank, or processor with minimal cleanup.",
        "Admin and tenant boundaries are tight enough that a small business can trust teammates in the app without exposing platform-level controls."
    ],
    "minimum_feature_threshold": [
        "Case intake, case ownership, due dates, and linked evidence checklist",
        "Invoice line items, invoice send/remind states, and customer payment action",
        "Proof ingestion for files plus timeline coverage for key dispute events",
        "Policy bundles and richer signer evidence",
        "Search across customer, invoice, policy, case, and proof"
    ],
    "minimum_security_threshold": [
        "Separate platform admin and tenant roles",
        "No tenant access to Sidekiq or other ops surfaces",
        "MFA for privileged users",
        "Public-link hardening with revoke/rotate controls and access logging",
        "Evidence manifest and stronger audit trail"
    ],
    "acceptable_known_gaps": [
        "Advanced dispatching and route optimization",
        "General-ledger accounting depth",
        "Broad integration marketplace",
        "Large-scale contact center and messaging suite",
        "Inventory, payroll, and ERP-style breadth"
    ],
    "recommended_beta_cohort": [
        "8 to 15 service SMBs",
        "1 to 20 employees",
        "Home services, studios, medspa/wellness, photography, or small professional services",
        "Businesses that already use deposits, cancellations, or milestone billing and have felt payment or dispute pain in the last 12 months"
    ],
    "pricing_direction_summary": "Recommended beta packaging: workspace-based base fee with included seats and limits on advanced automation/export volume, not a pure per-seat model.",
    "onboarding_and_migration_risk": [
        "Time-to-first-value will be poor without customer, appointment/job, and open-invoice import.",
        "Operators need prebuilt policy bundles and vertical templates or setup will feel like document work, not product value.",
        "Sample data and starter automations will reduce blank-state anxiety and speed understanding of the wedge."
    ],
}

RECOMMENDATION_SECTIONS = {
    "dispute_clarity": [
        "Add real case intake from invoice, job, appointment, and customer contexts.",
        "Introduce deadlines, owner assignment, checklisted evidence requirements, and structured outcomes.",
        "Show one plain-language case story: what happened, what policy applies, what is owed, what was attempted, and what still needs to happen.",
        "Export a bank- or client-ready packet directly from the case, not from a detached customer summary."
    ],
    "invoice_clarity": [
        "Add a true line-item model and normalize balances, credits, deposits, and write-offs.",
        "Track send, view, remind, retry, dispute, and resolution states explicitly.",
        "Expose payment actions and retry/failure history so the invoice tells the truth about its current state.",
        "Present a plain-language invoice story for operators and customers: what was billed, why, what protects it, what remains due."
    ],
    "policy_workflows": [
        "Support reusable policy bundles tied to common workflows such as booking, deposit, cancellation, no-show, scope change, and service completion.",
        "Add version supersession and required-policy rules so operators know which policy set must be acknowledged before work proceeds.",
        "Capture richer signer evidence including signer identity fields, timestamp provenance, IP, user agent, and document version.",
        "Provide resend, expire, revoke, and access-review controls through a proper operator workflow."
    ],
    "paid_worthiness": [
        "Proof ingestion, unified timeline continuity, and high-confidence export are the features that justify a new software line item.",
        "Search across customer, invoice, policy, case, and proof records must exist before busy operators will trust Dossier under pressure.",
        "Vertical templates and automation starters are necessary to reduce setup drag and make the wedge understandable in the first session."
    ],
    "differentiation": [
        "Position Dossier as the best proof, policy, and payment-defense layer for service SMBs.",
        "Integrate toward billing gravity and service-ops gravity rather than trying to replace QuickBooks, Jobber, Housecall Pro, or ServiceTitan.",
        "Win on cross-record clarity and dispute readiness, not on dispatch breadth."
    ],
    "security": [
        "Tighten tenant isolation and admin boundaries before expanding beta access.",
        "Add MFA, session review, public-link governance, stronger event integrity, and operator-visible auditability.",
        "Do not market evidence-grade trust until the integrity and export controls actually support that claim."
    ],
}

FUTURE_SURFACE = {
    "Cases": [
        "Create intake flow",
        "Task ownership",
        "Deadlines",
        "Evidence requirements",
        "Resolution outcomes"
    ],
    "Invoices": [
        "Line item model",
        "Payment-state model",
        "Reminder workflow states",
        "Customer-facing payment actions",
        "Richer ledger events"
    ],
    "Policies": [
        "Bundles",
        "Required policy rules",
        "Signer evidence fields",
        "Resend / expire / revoke behavior",
        "Version lifecycle"
    ],
    "Portal": [
        "Customer-facing record view for invoices",
        "Customer-facing record view for policies",
        "Customer-facing record view for requests",
        "Customer-facing record view for dispute evidence"
    ],
    "Security / Admin": [
        "MFA",
        "Stronger role segmentation",
        "Audit-log visibility",
        "Public-link controls",
        "Enterprise-ready auth boundaries"
    ],
}

ROADMAP = [
    {
        "priority": "P0",
        "title": "Split platform admin from tenant authority and lock down ops surfaces",
        "why_it_matters": "This closes the most serious launch blocker and removes tenant visibility into platform operations.",
        "user_workflow_unblocked": "Safe multi-tenant beta operation and delegated tenant administration.",
        "dependencies": "None; this should happen before any external beta access expansion.",
        "repo_touchpoints_if_inferable": "config/routes.rb; app/models/user.rb; app/controllers/users/registrations_controller.rb; app/services/onboarding/provision_workspace.rb",
        "risk_level": "High",
        "beta_value": "Required"
    },
    {
        "priority": "P0",
        "title": "Add privileged-user MFA, session review, and public-link controls",
        "why_it_matters": "Dossier cannot sell trust and evidence integrity while privileged access and public links remain lightly governed.",
        "user_workflow_unblocked": "Safer owner/admin collaboration and safer customer-facing signature/request links.",
        "dependencies": "Platform-admin split to define who is privileged.",
        "repo_touchpoints_if_inferable": "app/models/user.rb; config/initializers/session_store.rb; app/models/action_link.rb; app/controllers/action_links_controller.rb",
        "risk_level": "High",
        "beta_value": "Required"
    },
    {
        "priority": "P0",
        "title": "Ship case intake v1 with linked customer, invoice, job, policy, and payment context",
        "why_it_matters": "This is the first workflow where Dossier can genuinely earn money on the wedge instead of just storing fragments.",
        "user_workflow_unblocked": "Open a dispute/no-show/refund case and manage it from start to finish.",
        "dependencies": "Route/controller expansion, stronger event coverage, and at least minimal payment-state linkage.",
        "repo_touchpoints_if_inferable": "config/routes.rb; app/controllers/case_records_controller.rb; app/models/case_record.rb; app/models/case_task.rb",
        "risk_level": "Medium",
        "beta_value": "Very high"
    },
    {
        "priority": "P1",
        "title": "Rebuild invoices around operator clarity and payment reality",
        "why_it_matters": "Current invoices look complete but do not behave like a billing workflow.",
        "user_workflow_unblocked": "Draft, send, track, remind, collect, and explain invoice state with a single operator story.",
        "dependencies": "Line item model, send/remind events, customer payment action, and payment-state normalization.",
        "repo_touchpoints_if_inferable": "app/models/invoice.rb; app/controllers/invoices_controller.rb; app/views/invoices/*; new invoice-related migrations",
        "risk_level": "High",
        "beta_value": "Very high"
    },
    {
        "priority": "P1",
        "title": "Turn policy acknowledgments into reusable policy workflows",
        "why_it_matters": "Policies are one of Dossier's strongest early differentiators, but the current flow is too narrow and too manual.",
        "user_workflow_unblocked": "Require the right policy bundle by workflow, capture stronger signer evidence, and manage lifecycle states safely.",
        "dependencies": "Public-link controls and richer event taxonomy.",
        "repo_touchpoints_if_inferable": "app/controllers/settings/policies_controller.rb; app/models/policy_template.rb; app/models/policy_acknowledgment.rb; app/views/action_links/show.html.erb",
        "risk_level": "Medium",
        "beta_value": "High"
    },
    {
        "priority": "P1",
        "title": "Ship proof ingestion and retrieval",
        "why_it_matters": "Without actual files, notes, and message capture, the core wedge remains marketing language.",
        "user_workflow_unblocked": "Attach proof to the customer/job/invoice/case record and retrieve it under pressure.",
        "dependencies": "Attachment/message UI, storage access rules, search surface, and evidence manifest design.",
        "repo_touchpoints_if_inferable": "app/models/attachment.rb; app/models/message.rb; new controllers and views; app/services/evidence_packets/assembler.rb",
        "risk_level": "Medium",
        "beta_value": "High"
    },
    {
        "priority": "P1",
        "title": "Upgrade evidence export to a bank- and client-ready packet",
        "why_it_matters": "The packet is the most tangible expression of the wedge and the easiest way for customers to feel ROI.",
        "user_workflow_unblocked": "Export a dispute-ready narrative with manifest, chronology, policy proof, payment proof, and attachments.",
        "dependencies": "Case intake, proof ingestion, stronger event coverage, and integrity metadata.",
        "repo_touchpoints_if_inferable": "app/services/evidence_packets/assembler.rb; app/controllers/evidence_packets_controller.rb; app/views/evidence_packets/*; app/services/event_writer.rb",
        "risk_level": "Medium",
        "beta_value": "Very high"
    },
    {
        "priority": "P2",
        "title": "Add a narrow customer portal for invoices, policies, requests, and dispute evidence",
        "why_it_matters": "Portal continuity lowers operator back-and-forth and makes Dossier feel like a system instead of a set of admin pages.",
        "user_workflow_unblocked": "Customers can review, pay, sign, and respond from one controlled experience.",
        "dependencies": "Invoice and policy workflow completion plus public-link hardening.",
        "repo_touchpoints_if_inferable": "new portal controllers/views; app/controllers/action_links_controller.rb; invoice and policy flows",
        "risk_level": "Medium",
        "beta_value": "High"
    },
    {
        "priority": "P2",
        "title": "Reduce onboarding drag with imports, policy bundles, vertical templates, and starter automations",
        "why_it_matters": "Busy service SMBs will not tolerate heavy setup for a new category tool.",
        "user_workflow_unblocked": "Reach first value quickly after signup and understand the wedge without manual system design.",
        "dependencies": "Define the canonical beta workflows first.",
        "repo_touchpoints_if_inferable": "onboarding services, seeds/templates, settings surfaces, import services",
        "risk_level": "Low",
        "beta_value": "High"
    },
]

COMPETITOR_SOURCES = [
    ["Jobber", "Pricing", "Jobber pricing", "https://www.getjobber.com/pricing/", "Plan structure, reminders, payments, automations, user tiers"],
    ["Jobber", "Product", "Client Hub", "https://www.getjobber.com/features/client-hub/", "Portal, quote approval, payments, appointment visibility"],
    ["Jobber", "Product", "Collect requests and bookings", "https://www.getjobber.com/features/collect-requests-and-bookings/", "Lead intake and online booking"],
    ["Jobber", "Help", "Client Hub settings", "https://help.getjobber.com/hc/en-us/articles/115009571307-Client-Hub", "Signatures, request changes, secure email-based access"],
    ["Jobber", "Help", "User permissions", "https://help.getjobber.com/hc/en-us/articles/115009568687", "Preset and custom permissions, admin boundaries"],
    ["Housecall Pro", "Pricing", "Housecall Pro pricing", "https://www.housecallpro.com/pricing/", "Scheduling, quotes, invoices, payments, portal, reporting"],
    ["Housecall Pro", "Product", "Customer Portal", "https://www.housecallpro.com/features/customer-portal/", "Portal, estimate approval, online payment, reminders"],
    ["Housecall Pro", "Help", "Team member roles and permissions", "https://help.housecallpro.com/en/articles/1073431-employee-roles-permissions-explained", "Granular team permissions"],
    ["Housecall Pro", "Help", "Protect your account with 2FA", "https://help.housecallpro.com/en/articles/8536911-protect-your-account-with-two-factor-authentication", "Privileged login control"],
    ["Workiz", "Pricing", "Workiz pricing plans", "https://www.workiz.com/pricing-plans/", "Scheduling, automations, invoicing, payments, client portal, plan tiers"],
    ["Workiz", "Product", "Workiz features", "https://www.workiz.com/features/", "Dispatching, invoicing, estimates, online booking"],
    ["Workiz", "Product", "Automations", "https://www.workiz.com/features/automations/", "Reminder and review automation, unpaid-invoice follow-ups"],
    ["Workiz", "Help", "Online Booking FAQ", "https://help.workiz.com/hc/en-us/articles/39655104379921-Online-Booking-FAQ", "Deposits and online booking behavior"],
    ["Workiz", "Help", "Customizing team roles and permissions", "https://help.workiz.com/hc/en-us/articles/18055878133521-Customizing-team-roles-and-permissions", "Custom roles and permissions"],
    ["HoneyBook", "Pricing", "HoneyBook pricing", "https://www.honeybook.com/pricing", "Plans, client portal, proposals, contracts, payments, dispute support"],
    ["HoneyBook", "Help", "Membership plans", "https://help.honeybook.com/en/articles/2418282-your-honeybook-membership", "Automation, SMS reminders, team limits, reports"],
    ["HoneyBook", "Help", "Roles and permissions", "https://help.honeybook.com/en/articles/2209044-about-team-member-roles-and-permissions-in-honeybook", "Role model and admin boundaries"],
    ["HoneyBook", "Help", "Client portal visibility", "https://help.honeybook.com/en/articles/6428603-your-clients-experience-with-the-client-portal", "Files, messages, payments, shared details"],
    ["HoneyBook", "Help", "2-step verification login", "https://help.honeybook.com/en/articles/5872659-2-step-verification-login/", "Authentication hardening"],
    ["QuickBooks", "Pricing", "QuickBooks pricing", "https://quickbooks.intuit.com/pricing", "Pricing tiers and invoicing/reporting availability"],
    ["QuickBooks", "Product", "Payments invoicing", "https://quickbooks.intuit.com/payments/invoicing/", "Recurring payments, reminders, deposits, payment methods"],
    ["QuickBooks", "Product", "Estimates and proposals", "https://quickbooks.intuit.com/accounting/estimates-proposals/", "Deposits through secure portal and estimate conversion"],
    ["QuickBooks", "Help", "User roles and access rights", "https://quickbooks.intuit.com/learn-support/en-us/help-article/access-permissions/user-roles-access-rights-quickbooks-online/L66POfRrI_US_en_US", "Role tiers and custom roles"],
    ["QuickBooks", "Help", "Audit log", "https://quickbooks.intuit.com/learn-support/en-us/help-articles/learn-about-the-audit-log/00/262225", "Audit trail and admin access"],
    ["QuickBooks", "Help", "Intuit MFA / 2-step verification", "https://quickbooks.intuit.com/learn-support/en-us/help-articles/verify-your-account-with-multi-factor-authentication/00/261914", "MFA and authenticator support"],
    ["Stripe Radar", "Pricing", "Radar pricing", "https://stripe.com/us/radar/pricing", "Fraud screening, dispute prevention, Smart Disputes pricing"],
    ["Stripe Radar", "Product", "Radar overview", "https://stripe.com/us/radar", "Fraud detection, rules, analytics, dispute prevention"],
    ["Stripe", "Product", "Dispute management", "https://stripe.com/us/radar/dispute-management", "End-to-end dispute automation and Smart Disputes positioning"],
    ["Stripe", "Docs", "Smart Disputes", "https://docs.stripe.com/disputes/get-started/smart-disputes", "Automatic evidence packet creation and submission"],
    ["Stripe", "Docs", "Disputes", "https://docs.stripe.com/disputes", "Dispute lifecycle and automation surface"],
    ["ServiceTitan", "Pricing", "ServiceTitan pricing", "https://www.servicetitan.com/pricing", "Packages, per-technician pricing, breadth"],
    ["ServiceTitan", "Product", "All features", "https://www.servicetitan.com/features", "Dispatch, estimates, forms, client portal, reporting, APIs"],
    ["ServiceTitan", "Security", "ServiceTitan trust center", "https://security.servicetitan.com/", "Security program and trust center posture"],
    ["ServiceTitan", "Security", "MFA blog", "https://www.servicetitan.com/blog/servicetitan-mfa-data-security", "MFA emphasis for account protection"],
]


def weighted_score(scores: dict[str, int]) -> float:
    total = 0.0
    for key, _label, weight in CATEGORIES:
        total += scores[key] * weight
    return round(total, 2)


for name, competitor in COMPETITORS.items():
    competitor["weighted_score"] = weighted_score(competitor["scores"])


def markdown_table(headers: list[str], rows: list[list[object]]) -> str:
    header_row = "| " + " | ".join(headers) + " |"
    divider_row = "| " + " | ".join(["---"] * len(headers)) + " |"
    body_rows = []
    for row in rows:
        body_rows.append("| " + " | ".join(str(cell).replace("\n", "<br>") for cell in row) + " |")
    return "\n".join([header_row, divider_row, *body_rows])


def make_feature_rows() -> list[list[object]]:
    rows = []
    for item in FEATURE_INVENTORY:
        rows.append([
            item["module"],
            item["feature_name"],
            item["status"],
            item["backend_presence"],
            item["operator_ui_presence"],
            item["customer_ui_presence"],
            item["end_to_end_usable"],
            item["tests_present"],
            item["repo_evidence"],
            item["notes"],
        ])
    return rows


def make_competitor_matrix_rows() -> list[list[object]]:
    rows = []
    for name, competitor in COMPETITORS.items():
        scores = competitor["scores"]
        rows.append([
            name,
            competitor["classification"],
            scores["client_intake_and_crm"],
            scores["scheduling_and_job_flow"],
            scores["estimates_approvals_contracts_and_policy_capture"],
            scores["invoicing_reminders_payments_and_collections"],
            scores["dispute_prevention_and_dispute_response"],
            scores["proof_capture_and_evidence_organization"],
            scores["automation_and_triggers"],
            scores["customer_portal_self_serve_flows"],
            scores["reporting_and_operator_visibility"],
            scores["team_permissions_and_security_posture"],
            competitor["weighted_score"],
        ])
    return rows


def make_scoring_rows() -> list[list[object]]:
    return [
        [0, "Absent"],
        [1, "Minimal or very fragmented"],
        [2, "Basic but limited"],
        [3, "Solid core workflow"],
        [4, "Strong and mature"],
        [5, "Category-leading for this use case"],
    ]


def add_bullets(document: Document, items: list[str]) -> None:
    for item in items:
        document.add_paragraph(item, style="List Bullet")


def add_numbered(document: Document, items: list[str]) -> None:
    for item in items:
        document.add_paragraph(item, style="List Number")


def add_table(document: Document, headers: list[str], rows: list[list[object]]) -> None:
    table = document.add_table(rows=1, cols=len(headers))
    table.style = "Table Grid"
    hdr_cells = table.rows[0].cells
    for index, header in enumerate(headers):
        hdr_cells[index].text = str(header)
    for row in rows:
        cells = table.add_row().cells
        for index, value in enumerate(row):
            cells[index].text = str(value)


def section_break(document: Document) -> None:
    document.add_paragraph().add_run().add_break(WD_BREAK.PAGE)


def build_markdown() -> str:
    ranking_rows = [
        [name, competitor["classification"], competitor["weighted_score"], competitor["positioning"]]
        for name, competitor in sorted(COMPETITORS.items(), key=lambda item: item[1]["weighted_score"], reverse=True)
    ]

    repo_evidence_rows = [
        [path, obj_type, obj_name, explanation, state, confidence]
        for path, obj_type, obj_name, explanation, state, confidence in REPO_EVIDENCE
    ]

    security_rows = [
        [item["severity"], item["title"], item["impact"], item["evidence"], item["recommended_fix"]]
        for item in SECURITY_FINDINGS
    ]

    roadmap_rows = [
        [
            item["priority"],
            item["title"],
            item["why_it_matters"],
            item["user_workflow_unblocked"],
            item["dependencies"],
            item["repo_touchpoints_if_inferable"],
            item["risk_level"],
            item["beta_value"],
        ]
        for item in ROADMAP
    ]

    competitor_source_rows = [list(row) for row in COMPETITOR_SOURCES]

    md = []
    md.append("# Dossier Competitive And Security Assessment")
    md.append("")
    md.append("## Executive Summary")
    md.append("")
    md.append("**Decision:** `launch_only_if_specific_p0s_and_core_workflows_are_completed`")
    md.append("")
    md.extend(
        [
            "- Dossier has a credible wedge but not yet a sellable workflow. The current product is strongest in customers, jobs, appointments, policy templates, public signing, and the timeline-ledger concept.",
            "- The biggest product gap is that the painful workflows stop before resolution: no real dispute case intake, no complete invoice send/remind/collect flow, no proof vault, and no truly dispute-grade evidence packet.",
            "- The biggest security gap is admin-boundary failure. Tenant signups become global owners, and global owners can currently satisfy the Sidekiq access predicate.",
            "- The 90-day opportunity is not to broaden. It is to finish four workflows: secure admin boundaries, case intake, invoice clarity, and evidence-grade proof/policy continuity.",
            "- Dossier should win as the best proof, policy, and payment-defense system for service SMBs. It should not try to out-dispatch Jobber/Housecall Pro or out-account QuickBooks."
        ]
    )
    md.append("")
    md.append("## Assessment Scope And Method")
    md.append("")
    md.extend(
        [
            "- Repo truth was used for current-state product inventory, workflow completeness, and security posture.",
            "- Official competitor product, pricing, help-center, and security/trust pages current as of April 7, 2026 were used for all competitive claims.",
            "- `bundle exec rspec` is not green because of one failing recovery modal test. `bundle exec rubocop --cache false` and `bundle exec brakeman -q` both passed.",
            "- LibreOffice and Poppler are not available in this environment, so the document was content-checked but not visually rendered."
        ]
    )
    md.append("")
    md.append("## Ideal Customer Profile And Beta Lens")
    md.append("")
    md.extend(
        [
            "- Target segment: appointment- and project-based service SMBs with 1 to 20 employees.",
            "- Best-fit operators: owner-operators, office managers, and small admin teams that use invoices, appointments or jobs, deposits, cancellations, and policy acknowledgments.",
            "- Best-fit verticals: home services, field services, studios/personal services, medspa/wellness, photography/creative service shops, and small professional service firms.",
            "- Excluded in paid beta: enterprise dispatch organizations, payroll/inventory-heavy businesses, and companies seeking accounting-suite replacement."
        ]
    )
    md.append("")
    md.append("## Complete Feature Inventory")
    md.append("")
    md.append(markdown_table(
        ["Module", "Feature", "Status", "Backend", "Operator UI", "Customer UI", "E2E Usable", "Tests", "Repo Evidence", "Notes"],
        make_feature_rows()
    ))
    md.append("")
    md.append("### Repo Mismatches Called Out Explicitly")
    md.append("")
    md.extend(
        [
            "- Evidence packets only pull customer-subject events instead of a true cross-record dispute story.",
            "- There is no true proof-vault UI for attachments or messages despite the public positioning.",
            "- There is no meaningful payment collection, reminder, retry, or customer portal workflow.",
            "- The event taxonomy is too thin for disputes, refunds, cancellations, scope changes, and delivery proof."
        ]
    )
    md.append("")
    md.append("## Repo-Based Gap Analysis")
    md.append("")
    md.append("### Implemented But Thin")
    md.append("")
    add_list = [
        "Customers, jobs, and appointments are solid enough to support a small-service back office, but they do not yet answer the proof-defense question on their own.",
        "Policy templates and public signing are the most differentiated working area, but the lifecycle is still too narrow for a paid product.",
        "Invoice customization is useful, but the invoice workflow is still a document builder rather than a revenue workflow."
    ]
    md.extend(f"- {item}" for item in add_list)
    md.append("")
    md.append("### Scaffolded But Not Usable")
    md.append("")
    md.extend(f"- {item}" for item in [
        "Payments and payment attempts",
        "Recovery sequences",
        "Attachments",
        "Messages",
        "General integrations and webhook delivery handling",
        "Case tasks as an operator tool"
    ])
    md.append("")
    md.append("### Missing Critical Flows")
    md.append("")
    md.extend(f"- {item}" for item in [
        "Case creation and intake",
        "Invoice send/remind/collect/reconcile flow",
        "Customer-facing payment actions",
        "Proof ingestion and search",
        "Evidence-grade dispute export"
    ])
    md.append("")
    md.append("### Misaligned With Positioning")
    md.append("")
    md.extend(f"- {item}" for item in [
        "Marketing promise of a proof vault without proof-vault retrieval UX",
        "Billing and recovery positioning without payment collection or recovery execution",
        "Dispute-ready export promise without cross-record chronology or manifest",
        "Trust-and-security positioning while tenant owners can satisfy the Sidekiq access predicate"
    ])
    md.append("")
    md.append("### Top 10 Gap List")
    md.append("")
    md.extend(f"{index}. {item}" for index, item in enumerate(TOP_10_GAPS, start=1))
    md.append("")
    md.append("### Workflow Breakdowns")
    md.append("")
    for workflow in WORKFLOW_BREAKDOWNS:
        md.append(f"#### {workflow['workflow']}")
        md.append("")
        md.append(f"- Current state: {workflow['current_state']}")
        md.append(f"- Why it matters: {workflow['why_it_matters']}")
        md.append("")
    md.append("### Direct Answers To Core Product Questions")
    md.append("")
    md.append("#### What Workflows Create Immediate ROI?")
    md.append("")
    md.extend(f"- {item}" for item in CORE_QUESTION_ANSWERS["immediate_roi_workflows"])
    md.append("")
    md.append("#### What Is Promised But Unsupported?")
    md.append("")
    md.extend(f"- {item}" for item in CORE_QUESTION_ANSWERS["promised_but_unsupported"])
    md.append("")
    md.append("#### What Blocks Someone From Paying Today?")
    md.append("")
    md.extend(f"- {item}" for item in CORE_QUESTION_ANSWERS["blocks_paying_today"])
    md.append("")
    md.append("#### What Is Tolerable For Beta Vs Launch-Blocking?")
    md.append("")
    md.append("- Tolerable for beta:")
    md.extend(f"  - {item}" for item in CORE_QUESTION_ANSWERS["tolerable_for_beta"])
    md.append("- Launch-blocking:")
    md.extend(f"  - {item}" for item in CORE_QUESTION_ANSWERS["launch_blocking"])
    md.append("")
    md.append("#### Where Does Continuity Break Today?")
    md.append("")
    md.extend(f"- {item}" for item in CORE_QUESTION_ANSWERS["continuity_breaks"])
    md.append("")
    md.append("## Competitor Matrix")
    md.append("")
    md.append(markdown_table(
        ["Product", "Classification", "CRM", "Sched", "Est/Policy", "Invoice", "Dispute", "Proof", "Auto", "Portal", "Report", "Security", "Weighted"],
        make_competitor_matrix_rows()
    ))
    md.append("")
    md.append("### Competitive Ranking")
    md.append("")
    md.append(markdown_table(
        ["Product", "Classification", "Weighted Score", "Assessment"],
        ranking_rows
    ))
    md.append("")
    md.append("### Narrative Findings")
    md.append("")
    md.extend(f"- {item}" for item in COMPETITOR_FINDINGS)
    md.append("")
    md.append("## Where Dossier Should Win And Not Compete")
    md.append("")
    md.append("### Where Dossier Can Win")
    md.append("")
    md.extend(f"- {item}" for item in WIN_AND_AVOID["where_to_win"])
    md.append("")
    md.append("### Where Dossier Should Not Compete")
    md.append("")
    md.extend(f"- {item}" for item in WIN_AND_AVOID["where_not_to_compete"])
    md.append("")
    md.append("## What Must Change To Be Worth Paying For")
    md.append("")
    md.extend(f"- {item}" for item in [
        "Dossier must become the easiest place to assemble a defendable story: what was promised, what was signed, what was delivered, what was billed, what was paid, and what is disputed.",
        "The product must stop forcing operators to mentally stitch together cases, invoices, policies, and payments across separate pages.",
        "It needs real evidence ingestion, richer event coverage, and a dispute packet an operator would trust without rewriting it in Google Docs.",
        "It must shorten time-to-value through imports, starter policies, and vertical templates so setup feels like protection, not paperwork."
    ])
    md.append("")
    md.append("### Dispute Clarity")
    md.append("")
    md.extend(f"- {item}" for item in RECOMMENDATION_SECTIONS["dispute_clarity"])
    md.append("")
    md.append("### Invoice Clarity")
    md.append("")
    md.extend(f"- {item}" for item in RECOMMENDATION_SECTIONS["invoice_clarity"])
    md.append("")
    md.append("### Policy Workflows")
    md.append("")
    md.extend(f"- {item}" for item in RECOMMENDATION_SECTIONS["policy_workflows"])
    md.append("")
    md.append("### Paid Worthiness")
    md.append("")
    md.extend(f"- {item}" for item in RECOMMENDATION_SECTIONS["paid_worthiness"])
    md.append("")
    md.append("### Differentiation")
    md.append("")
    md.extend(f"- {item}" for item in RECOMMENDATION_SECTIONS["differentiation"])
    md.append("")
    md.append("### Security")
    md.append("")
    md.extend(f"- {item}" for item in RECOMMENDATION_SECTIONS["security"])
    md.append("")
    md.append("## Security Upgrades Required For Multi-Tenant Scale")
    md.append("")
    md.append(markdown_table(
        ["Severity", "Finding", "Impact", "Evidence", "Recommended Fix"],
        security_rows
    ))
    md.append("")
    md.append("### P0 Fixes")
    md.append("")
    md.extend(f"- {item}" for item in [
        "Split platform admins from tenant owners and immediately lock /ops/sidekiq to internal admins only.",
        "Stop assigning self-serve customers a global owner role.",
        "Require MFA for privileged users and add session review and forced logout controls."
    ])
    md.append("")
    md.append("### P1 Hardening")
    md.append("")
    md.extend(f"- {item}" for item in [
        "Hash and rotate public-link tokens, add throttling, and expose revoke/resend/access-review controls.",
        "Introduce a stronger evidence-integrity model: chained event digests, attachment hashing, and export manifests.",
        "Move authorization toward resource-aware policy scopes and clearer least-privilege defaults.",
        "Define webhook signature verification, secret encryption, and replay protection before enabling real provider integrations."
    ])
    md.append("")
    md.append("### Scalable Control Model")
    md.append("")
    md.extend(f"- {item}" for item in SCALABLE_CONTROL_MODEL)
    md.append("")
    md.append("### Recommended Admin Boundary Model")
    md.append("")
    md.extend(f"- {item}" for item in ADMIN_BOUNDARY_MODEL)
    md.append("")
    md.append("### Beta Launch Blockers")
    md.append("")
    md.extend(f"- {item}" for item in BETA_LAUNCH_BLOCKERS)
    md.append("")
    md.append("## Paid-Beta Readiness And Pricing Direction")
    md.append("")
    md.append("### Paid-Beta Success Definition")
    md.append("")
    md.extend(f"- {item}" for item in PAID_BETA["success_definition"])
    md.append("")
    md.append("### Minimum Feature Threshold")
    md.append("")
    md.extend(f"- {item}" for item in PAID_BETA["minimum_feature_threshold"])
    md.append("")
    md.append("### Minimum Security Threshold")
    md.append("")
    md.extend(f"- {item}" for item in PAID_BETA["minimum_security_threshold"])
    md.append("")
    md.append("### Acceptable Known Gaps")
    md.append("")
    md.extend(f"- {item}" for item in PAID_BETA["acceptable_known_gaps"])
    md.append("")
    md.append("### Recommended Beta Cohort")
    md.append("")
    md.extend(f"- {item}" for item in PAID_BETA["recommended_beta_cohort"])
    md.append("")
    md.append("### Pricing And Packaging Direction")
    md.append("")
    md.append(f"- Workspace-based pricing: {PRICING_DIRECTION['workspace_based_pricing']}")
    md.append(f"- Workflow-volume pricing: {PRICING_DIRECTION['workflow_volume_pricing']}")
    md.append(f"- Seat plus workspace hybrid: {PRICING_DIRECTION['seat_plus_workspace_hybrid']}")
    md.append(f"- Recommendation: {PRICING_DIRECTION['recommendation']}")
    md.append("")
    md.append("### Onboarding And Migration Risk")
    md.append("")
    md.extend(f"- {item}" for item in PAID_BETA["onboarding_and_migration_risk"])
    md.append("")
    md.append("## 90-Day Roadmap With P0 / P1 / P2")
    md.append("")
    md.append(markdown_table(
        ["Priority", "Title", "Why It Matters", "Workflow Unblocked", "Dependencies", "Repo Touchpoints", "Risk", "Beta Value"],
        roadmap_rows
    ))
    md.append("")
    md.append("### Future Product Surface")
    md.append("")
    for area, items in FUTURE_SURFACE.items():
        md.append(f"#### {area}")
        md.append("")
        md.extend(f"- {item}" for item in items)
        md.append("")
    md.append("")
    md.append("## Beta Readiness Gate")
    md.append("")
    md.extend(f"- {item}" for item in [
        "Security blocker status: not ready today.",
        "Core workflow completeness: not ready today.",
        "Evidence integrity readiness: not ready today.",
        "Customer value clarity: wedge is clear, workflow is not.",
        "Onboarding friction: too high today.",
        "Packaging clarity: direction is clear enough to shape beta pricing after core workflows ship."
    ])
    md.append("")
    md.append("**Final Gate:** `launch_only_if_specific_p0s_and_core_workflows_are_completed`")
    md.append("")
    md.append("## Appendix A Repo Evidence Index")
    md.append("")
    md.append(markdown_table(
        ["File Path", "Object Type", "Object Name", "Short Explanation", "Workflow State", "Confidence"],
        repo_evidence_rows
    ))
    md.append("")
    md.append("## Appendix B Competitor Source Index")
    md.append("")
    md.append(markdown_table(
        ["Product", "Type", "Title", "URL", "Used For"],
        competitor_source_rows
    ))
    md.append("")
    md.append("## Appendix C Scoring Rubric")
    md.append("")
    md.append(markdown_table(
        ["Score", "Meaning"],
        make_scoring_rows()
    ))
    md.append("")
    md.append("### Category Weights")
    md.append("")
    md.append(markdown_table(
        ["Category", "Weight"],
        [[label, weight] for _key, label, weight in CATEGORIES]
    ))
    md.append("")
    md.append("## Appendix D Security Findings Register")
    md.append("")
    for item in SECURITY_FINDINGS:
        md.append(f"### {item['severity']} - {item['title']}")
        md.append("")
        md.append(f"- Finding: {item['finding']}")
        md.append(f"- Impact: {item['impact']}")
        md.append(f"- Evidence: {item['evidence']}")
        md.append(f"- Recommended fix: {item['recommended_fix']}")
        md.append("")
    md.append("## Appendix E Roadmap Dependency Map")
    md.append("")
    md.extend(f"{index}. {item}" for index, item in enumerate([
        "Admin boundary split precedes every external beta expansion and any sensitive operator delegation.",
        "MFA and public-link hardening should ship before heavier portal or signature workflows.",
        "Case intake, proof ingestion, and invoice-state normalization must converge before evidence export v2.",
        "Policy bundles and signer-evidence upgrades should land before a broader customer portal rollout.",
        "Imports and vertical templates should follow the finalization of canonical beta workflows, not precede them."
    ], start=1))
    md.append("")
    return "\n".join(md) + "\n"


def build_docx(markdown_text: str) -> None:
    document = Document()
    document.styles["Normal"].font.name = "Aptos"
    document.styles["Normal"].font.size = Pt(10)
    document.styles["Heading 1"].font.name = "Aptos Display"
    document.styles["Heading 2"].font.name = "Aptos Display"
    document.styles["Heading 3"].font.name = "Aptos Display"

    document.add_heading("Dossier Competitive And Security Assessment", level=0)
    document.add_paragraph("Date: April 7, 2026")
    document.add_paragraph("Objective: Produce a decision-ready competitive, product, and security assessment for Dossier, then convert that assessment into a paid-beta readiness roadmap for appointment- and project-based service SMBs.")

    document.add_heading("Executive Summary", level=1)
    document.add_paragraph("Decision: launch_only_if_specific_p0s_and_core_workflows_are_completed")
    add_bullets(document, [
        "Dossier has a credible wedge but not yet a sellable workflow. The current product is strongest in customers, jobs, appointments, policy templates, public signing, and the timeline-ledger concept.",
        "The biggest product gap is that the painful workflows stop before resolution: no real dispute case intake, no complete invoice send/remind/collect flow, no proof vault, and no truly dispute-grade evidence packet.",
        "The biggest security gap is admin-boundary failure. Tenant signups become global owners, and global owners can currently satisfy the Sidekiq access predicate.",
        "The 90-day opportunity is not to broaden. It is to finish four workflows: secure admin boundaries, case intake, invoice clarity, and evidence-grade proof/policy continuity.",
        "Dossier should win as the best proof, policy, and payment-defense system for service SMBs. It should not try to out-dispatch Jobber/Housecall Pro or out-account QuickBooks."
    ])

    document.add_heading("Assessment Scope And Method", level=1)
    add_bullets(document, [
        "Repo truth was used for current-state product inventory, workflow completeness, and security posture.",
        "Official competitor product, pricing, help-center, and security/trust pages current as of April 7, 2026 were used for all competitive claims.",
        "bundle exec rspec is not green because of one failing recovery modal test. bundle exec rubocop --cache false and bundle exec brakeman -q both passed.",
        "LibreOffice and Poppler are not available in this environment, so the document was content-checked but not visually rendered."
    ])

    document.add_heading("Ideal Customer Profile And Beta Lens", level=1)
    add_bullets(document, [
        "Target segment: appointment- and project-based service SMBs with 1 to 20 employees.",
        "Best-fit operators: owner-operators, office managers, and small admin teams that use invoices, appointments or jobs, deposits, cancellations, and policy acknowledgments.",
        "Best-fit verticals: home services, field services, studios/personal services, medspa/wellness, photography/creative service shops, and small professional service firms.",
        "Excluded in paid beta: enterprise dispatch organizations, payroll/inventory-heavy businesses, and companies seeking accounting-suite replacement."
    ])

    section_break(document)

    document.add_heading("Complete Feature Inventory", level=1)
    add_table(document, ["Module", "Feature", "Status", "Backend", "Operator UI", "Customer UI", "E2E", "Tests", "Repo Evidence", "Notes"], [
        [item["module"], item["feature_name"], item["status"], item["backend_presence"], item["operator_ui_presence"], item["customer_ui_presence"], item["end_to_end_usable"], item["tests_present"], item["repo_evidence"], item["notes"]]
        for item in FEATURE_INVENTORY
    ])

    document.add_heading("Repo Mismatches Called Out Explicitly", level=2)
    add_bullets(document, [
        "Evidence packets only pull customer-subject events instead of a true cross-record dispute story.",
        "There is no true proof-vault UI for attachments or messages despite the public positioning.",
        "There is no meaningful payment collection, reminder, retry, or customer portal workflow.",
        "The event taxonomy is too thin for disputes, refunds, cancellations, scope changes, and delivery proof."
    ])

    document.add_heading("Repo-Based Gap Analysis", level=1)
    document.add_heading("Implemented But Thin", level=2)
    add_bullets(document, [
        "Customers, jobs, and appointments are solid enough to support a small-service back office, but they do not yet answer the proof-defense question on their own.",
        "Policy templates and public signing are the most differentiated working area, but the lifecycle is still too narrow for a paid product.",
        "Invoice customization is useful, but the invoice workflow is still a document builder rather than a revenue workflow."
    ])
    document.add_heading("Scaffolded But Not Usable", level=2)
    add_bullets(document, [
        "Payments and payment attempts",
        "Recovery sequences",
        "Attachments",
        "Messages",
        "General integrations and webhook delivery handling",
        "Case tasks as an operator tool"
    ])
    document.add_heading("Missing Critical Flows", level=2)
    add_bullets(document, [
        "Case creation and intake",
        "Invoice send/remind/collect/reconcile flow",
        "Customer-facing payment actions",
        "Proof ingestion and search",
        "Evidence-grade dispute export"
    ])
    document.add_heading("Misaligned With Positioning", level=2)
    add_bullets(document, [
        "Marketing promise of a proof vault without proof-vault retrieval UX",
        "Billing and recovery positioning without payment collection or recovery execution",
        "Dispute-ready export promise without cross-record chronology or manifest",
        "Trust-and-security positioning while tenant owners can satisfy the Sidekiq access predicate"
    ])
    document.add_heading("Top 10 Gap List", level=2)
    add_numbered(document, TOP_10_GAPS)
    document.add_heading("Workflow Breakdowns", level=2)
    for workflow in WORKFLOW_BREAKDOWNS:
        document.add_heading(workflow["workflow"], level=3)
        add_bullets(document, [
            f"Current state: {workflow['current_state']}",
            f"Why it matters: {workflow['why_it_matters']}"
        ])
    document.add_heading("Direct Answers To Core Product Questions", level=2)
    document.add_heading("What Workflows Create Immediate ROI?", level=3)
    add_bullets(document, CORE_QUESTION_ANSWERS["immediate_roi_workflows"])
    document.add_heading("What Is Promised But Unsupported?", level=3)
    add_bullets(document, CORE_QUESTION_ANSWERS["promised_but_unsupported"])
    document.add_heading("What Blocks Someone From Paying Today?", level=3)
    add_bullets(document, CORE_QUESTION_ANSWERS["blocks_paying_today"])
    document.add_heading("What Is Tolerable For Beta Vs Launch-Blocking?", level=3)
    document.add_paragraph("Tolerable for beta:")
    add_bullets(document, CORE_QUESTION_ANSWERS["tolerable_for_beta"])
    document.add_paragraph("Launch-blocking:")
    add_bullets(document, CORE_QUESTION_ANSWERS["launch_blocking"])
    document.add_heading("Where Does Continuity Break Today?", level=3)
    add_bullets(document, CORE_QUESTION_ANSWERS["continuity_breaks"])

    section_break(document)

    document.add_heading("Competitor Matrix", level=1)
    add_table(document, ["Product", "Class", "CRM", "Sched", "Est/Policy", "Invoice", "Dispute", "Proof", "Auto", "Portal", "Report", "Security", "Weighted"], make_competitor_matrix_rows())
    document.add_heading("Narrative Findings", level=2)
    add_bullets(document, COMPETITOR_FINDINGS)

    document.add_heading("Where Dossier Should Win And Not Compete", level=1)
    document.add_heading("Where Dossier Can Win", level=2)
    add_bullets(document, WIN_AND_AVOID["where_to_win"])
    document.add_heading("Where Dossier Should Not Compete", level=2)
    add_bullets(document, WIN_AND_AVOID["where_not_to_compete"])

    document.add_heading("What Must Change To Be Worth Paying For", level=1)
    add_bullets(document, [
        "Dossier must become the easiest place to assemble a defendable story: what was promised, what was signed, what was delivered, what was billed, what was paid, and what is disputed.",
        "The product must stop forcing operators to mentally stitch together cases, invoices, policies, and payments across separate pages.",
        "It needs real evidence ingestion, richer event coverage, and a dispute packet an operator would trust without rewriting it in Google Docs.",
        "It must shorten time-to-value through imports, starter policies, and vertical templates so setup feels like protection, not paperwork."
    ])
    document.add_heading("Dispute Clarity", level=2)
    add_bullets(document, RECOMMENDATION_SECTIONS["dispute_clarity"])
    document.add_heading("Invoice Clarity", level=2)
    add_bullets(document, RECOMMENDATION_SECTIONS["invoice_clarity"])
    document.add_heading("Policy Workflows", level=2)
    add_bullets(document, RECOMMENDATION_SECTIONS["policy_workflows"])
    document.add_heading("Paid Worthiness", level=2)
    add_bullets(document, RECOMMENDATION_SECTIONS["paid_worthiness"])
    document.add_heading("Differentiation", level=2)
    add_bullets(document, RECOMMENDATION_SECTIONS["differentiation"])
    document.add_heading("Security", level=2)
    add_bullets(document, RECOMMENDATION_SECTIONS["security"])

    section_break(document)

    document.add_heading("Security Upgrades Required For Multi-Tenant Scale", level=1)
    add_table(document, ["Severity", "Title", "Impact", "Evidence", "Recommended Fix"], [
        [item["severity"], item["title"], item["impact"], item["evidence"], item["recommended_fix"]]
        for item in SECURITY_FINDINGS
    ])
    document.add_heading("P0 Fixes", level=2)
    add_bullets(document, [
        "Split platform admins from tenant owners and immediately lock /ops/sidekiq to internal admins only.",
        "Stop assigning self-serve customers a global owner role.",
        "Require MFA for privileged users and add session review and forced logout controls."
    ])
    document.add_heading("P1 Hardening", level=2)
    add_bullets(document, [
        "Hash and rotate public-link tokens, add throttling, and expose revoke/resend/access-review controls.",
        "Introduce a stronger evidence-integrity model: chained event digests, attachment hashing, and export manifests.",
        "Move authorization toward resource-aware policy scopes and clearer least-privilege defaults.",
        "Define webhook signature verification, secret encryption, and replay protection before enabling real provider integrations."
    ])
    document.add_heading("Scalable Control Model", level=2)
    add_bullets(document, SCALABLE_CONTROL_MODEL)
    document.add_heading("Recommended Admin Boundary Model", level=2)
    add_bullets(document, ADMIN_BOUNDARY_MODEL)
    document.add_heading("Beta Launch Blockers", level=2)
    add_bullets(document, BETA_LAUNCH_BLOCKERS)

    document.add_heading("Paid-Beta Readiness And Pricing Direction", level=1)
    document.add_heading("Paid-Beta Success Definition", level=2)
    add_bullets(document, PAID_BETA["success_definition"])
    document.add_heading("Minimum Feature Threshold", level=2)
    add_bullets(document, PAID_BETA["minimum_feature_threshold"])
    document.add_heading("Minimum Security Threshold", level=2)
    add_bullets(document, PAID_BETA["minimum_security_threshold"])
    document.add_heading("Acceptable Known Gaps", level=2)
    add_bullets(document, PAID_BETA["acceptable_known_gaps"])
    document.add_heading("Recommended Beta Cohort", level=2)
    add_bullets(document, PAID_BETA["recommended_beta_cohort"])
    document.add_heading("Pricing And Packaging Direction", level=2)
    add_bullets(document, [
        f"Workspace-based pricing: {PRICING_DIRECTION['workspace_based_pricing']}",
        f"Workflow-volume pricing: {PRICING_DIRECTION['workflow_volume_pricing']}",
        f"Seat plus workspace hybrid: {PRICING_DIRECTION['seat_plus_workspace_hybrid']}",
        f"Recommendation: {PRICING_DIRECTION['recommendation']}"
    ])
    document.add_heading("Onboarding And Migration Risk", level=2)
    add_bullets(document, PAID_BETA["onboarding_and_migration_risk"])

    document.add_heading("90-Day Roadmap With P0 / P1 / P2", level=1)
    add_table(document, ["Priority", "Title", "Why It Matters", "Workflow Unblocked", "Dependencies", "Repo Touchpoints", "Risk", "Beta Value"], [
        [item["priority"], item["title"], item["why_it_matters"], item["user_workflow_unblocked"], item["dependencies"], item["repo_touchpoints_if_inferable"], item["risk_level"], item["beta_value"]]
        for item in ROADMAP
    ])
    document.add_heading("Future Product Surface", level=2)
    for area, items in FUTURE_SURFACE.items():
        document.add_heading(area, level=3)
        add_bullets(document, items)
    document.add_heading("Beta Readiness Gate", level=1)
    add_bullets(document, [
        "Security blocker status: not ready today.",
        "Core workflow completeness: not ready today.",
        "Evidence integrity readiness: not ready today.",
        "Customer value clarity: wedge is clear, workflow is not.",
        "Onboarding friction: too high today.",
        "Packaging clarity: direction is clear enough to shape beta pricing after core workflows ship."
    ])
    document.add_paragraph("Final Gate: launch_only_if_specific_p0s_and_core_workflows_are_completed")

    section_break(document)

    document.add_heading("Appendix A Repo Evidence Index", level=1)
    add_table(document, ["File Path", "Type", "Object", "Explanation", "State", "Confidence"], REPO_EVIDENCE)

    document.add_heading("Appendix B Competitor Source Index", level=1)
    add_table(document, ["Product", "Type", "Title", "URL", "Used For"], COMPETITOR_SOURCES)

    document.add_heading("Appendix C Scoring Rubric", level=1)
    add_table(document, ["Score", "Meaning"], make_scoring_rows())
    add_table(document, ["Category", "Weight"], [[label, weight] for _key, label, weight in CATEGORIES])

    document.add_heading("Appendix D Security Findings Register", level=1)
    for item in SECURITY_FINDINGS:
        document.add_heading(f"{item['severity']} - {item['title']}", level=2)
        add_bullets(document, [
            f"Finding: {item['finding']}",
            f"Impact: {item['impact']}",
            f"Evidence: {item['evidence']}",
            f"Recommended fix: {item['recommended_fix']}"
        ])

    document.add_heading("Appendix E Roadmap Dependency Map", level=1)
    add_numbered(document, [
        "Admin boundary split precedes every external beta expansion and any sensitive operator delegation.",
        "MFA and public-link hardening should ship before heavier portal or signature workflows.",
        "Case intake, proof ingestion, and invoice-state normalization must converge before evidence export v2.",
        "Policy bundles and signer-evidence upgrades should land before a broader customer portal rollout.",
        "Imports and vertical templates should follow the finalization of canonical beta workflows, not precede them."
    ])

    document.save(OUTPUT_DOCX)


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    TMP_DIR.mkdir(parents=True, exist_ok=True)
    markdown_text = build_markdown()
    OUTPUT_MD.write_text(markdown_text, encoding="utf-8")
    build_docx(markdown_text)
    note = dedent(
        """
        Report generated successfully.
        Visual rendering QA was not performed because LibreOffice and Poppler are not installed in this environment.
        Source files:
        - output/doc/dossier_competitive_assessment_2026-04-07.md
        - output/doc/dossier_competitive_assessment_2026-04-07.docx
        """
    ).strip() + "\n"
    (TMP_DIR / "dossier_assessment_generation_notes.txt").write_text(note, encoding="utf-8")
    print(note)


if __name__ == "__main__":
    main()
