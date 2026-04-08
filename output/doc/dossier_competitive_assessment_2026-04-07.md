# Dossier Competitive And Security Assessment

## Executive Summary

**Decision:** `launch_only_if_specific_p0s_and_core_workflows_are_completed`

- Dossier has a credible wedge but not yet a sellable workflow. The current product is strongest in customers, jobs, appointments, policy templates, public signing, and the timeline-ledger concept.
- The biggest product gap is that the painful workflows stop before resolution: no real dispute case intake, no complete invoice send/remind/collect flow, no proof vault, and no truly dispute-grade evidence packet.
- The biggest security gap is admin-boundary failure. Tenant signups become global owners, and global owners can currently satisfy the Sidekiq access predicate.
- The 90-day opportunity is not to broaden. It is to finish four workflows: secure admin boundaries, case intake, invoice clarity, and evidence-grade proof/policy continuity.
- Dossier should win as the best proof, policy, and payment-defense system for service SMBs. It should not try to out-dispatch Jobber/Housecall Pro or out-account QuickBooks.

## Assessment Scope And Method

- Repo truth was used for current-state product inventory, workflow completeness, and security posture.
- Official competitor product, pricing, help-center, and security/trust pages current as of April 7, 2026 were used for all competitive claims.
- `bundle exec rspec` is not green because of one failing recovery modal test. `bundle exec rubocop --cache false` and `bundle exec brakeman -q` both passed.
- LibreOffice and Poppler are not available in this environment, so the document was content-checked but not visually rendered.

## Ideal Customer Profile And Beta Lens

- Target segment: appointment- and project-based service SMBs with 1 to 20 employees.
- Best-fit operators: owner-operators, office managers, and small admin teams that use invoices, appointments or jobs, deposits, cancellations, and policy acknowledgments.
- Best-fit verticals: home services, field services, studios/personal services, medspa/wellness, photography/creative service shops, and small professional service firms.
- Excluded in paid beta: enterprise dispatch organizations, payroll/inventory-heavy businesses, and companies seeking accounting-suite replacement.

## Complete Feature Inventory

| Module | Feature | Status | Backend | Operator UI | Customer UI | E2E Usable | Tests | Repo Evidence | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Core records | Customers | implemented | Workspace-scoped model and full controller flow | Index, show, new, edit, delete | None | Yes | Yes | app/controllers/customers_controller.rb; app/views/customers/_details.html.erb; spec/requests/customers_spec.rb | Best current example of a complete workspace-scoped record flow. |
| Core records | Jobs | implemented | Workspace-scoped model and CRUD controller | Index, show, new, edit, delete | None | Yes | Partial | app/controllers/jobs_controller.rb; app/views/jobs/_details.html.erb; spec/requests/workspace_authorization_spec.rb | Usable for simple job tracking, but not yet linked to approvals, scope changes, or delivery proof. |
| Core records | Appointments | implemented | Workspace-scoped model, calendar loading, CRUD | Calendar/index, show, new, edit, delete | Indirect only via public links in other flows | Yes | Yes | app/controllers/appointments_controller.rb; app/views/appointments/_page.html.erb; spec/requests/appointments_spec.rb | Useful scheduling baseline, but confirmation and reminder events are still thin. |
| Core records | Invoices | partial | Workspace-scoped model, CRUD, custom fields, policy snapshots | Index, show, new, edit, delete | None | No | Yes | app/controllers/invoices_controller.rb; app/models/invoice.rb; app/views/invoices/_details.html.erb; spec/models/invoice_spec.rb | Strong document shell, but not a real invoice workflow because line items, send/remind states, collection, and portal flows are absent. |
| Core records | Payments | scaffolded | Model, associations, dashboard aggregation | Read-only counts on invoice details | None | No | No | app/models/payment.rb; app/controllers/invoices_controller.rb; app/views/invoices/_details.html.erb | No create, collect, refund, reconcile, or import workflow. |
| Core records | Payment attempts | scaffolded | Model and invoice association | Read-only counts and latest timestamp | None | No | No | app/models/payment_attempt.rb; app/views/invoices/_details.html.erb | No retry engine, provider webhook ingestion, or operator follow-through. |
| Proof system | Event ledger | partial | Workspace-scoped append-oriented event writer and taxonomy validation | Timeline on dashboard and record detail pages | Indirectly through public completion flows | Partially | Indirect | app/models/event.rb; app/services/event_writer.rb; app/models/event_taxonomy.rb; app/views/shared/_timeline.html.erb | Core idea is strong, but coverage is incomplete and evidence-grade immutability is not enforced. |
| Proof system | Audit entries | partial | AuditEntry writes on many controller actions | None | None | No | Indirect | app/controllers/authenticated_controller.rb; db/schema.rb; spec/requests/workspace_authorization_spec.rb | Useful raw record, but no operator-facing audit trail, retention control, or tamper-evidence story. |
| Proof system | Evidence packets | misaligned_with_positioning | Assembler service and printable view | Customer evidence packet modal/page | None | No | Yes | app/services/evidence_packets/assembler.rb; app/controllers/evidence_packets_controller.rb; app/views/evidence_packets/_details.html.erb; spec/requests/record_details_spec.rb | Packet is useful as a record summary, but it does not yet assemble a dispute-ready cross-record chronology or chain of custody. |
| Proof system | Attachments | scaffolded | Workspace-scoped polymorphic model | None | None | No | No | app/models/attachment.rb; db/schema.rb | The product markets a proof vault, but general attachment ingestion and retrieval are absent. |
| Proof system | Messages | scaffolded | Model supports email, SMS, internal directions and statuses | None | None | No | No | app/models/message.rb; db/schema.rb | No inbox, no outbound send, no import, and no thread retrieval in the operator experience. |
| Protection system | Policy templates | implemented | Workspace-scoped CRUD, PDF attachment support, version field | Index, show, new, edit, delete, request signature | Indirect via public action link | Yes | Yes | app/controllers/settings/policies_controller.rb; app/models/policy_template.rb; spec/requests/policies_management_spec.rb | One of the better-built flows today; still needs bundles and lifecycle controls for beta. |
| Protection system | Policy acknowledgments | partial | Snapshotting, signer fields, attachment carry-forward | Recent acknowledgment history on policy pages | Public sign flow | Partially | Yes | app/models/policy_acknowledgment.rb; app/controllers/settings/policies_controller.rb; app/views/action_links/show.html.erb; spec/requests/action_links_spec.rb | Core acceptance capture exists, but decline, resend, revoke, bundle, and required-policy rules are missing. |
| Protection system | Action links | partial | Secure token, expiry, subject polymorphism, completion writer | Generated from policy settings only | Public link completion page | Partially | Yes | app/models/action_link.rb; app/controllers/action_links_controller.rb; app/services/action_links/completer.rb; spec/models/public_token_security_spec.rb | Useful primitive, but lacks an operator control plane for resend, revoke, and access review. |
| Protection system | Invoice policy snapshots | partial | Automatic snapshot sync from acknowledged policies | Shown on invoice detail view | None | Partially | Yes | app/models/invoice.rb; app/views/invoices/_details.html.erb; spec/models/invoice_spec.rb | Good differentiator, but invoice state and policy enforcement are not yet connected to collection or dispute workflows. |
| Recovery and disputes | Recovery sequences | scaffolded | Model, index/show/edit/update, metadata panel | Queue and detail views | None | No | Yes, but failing suite includes recovery modal | app/controllers/recovery_sequences_controller.rb; app/models/recovery_sequence.rb; app/views/recovery_sequences/_details.html.erb; spec/system/recovery_sequence_modals_spec.rb | Looks like a queue, but there is no create path, cadence execution, reminder send, or stop/start engine. |
| Recovery and disputes | Case records | partial | Model, show/edit/update/delete, linked tasks | Index, show, edit, delete | None | No | Yes | app/controllers/case_records_controller.rb; app/models/case_record.rb; app/views/case_records/_details.html.erb; spec/requests/record_details_spec.rb | There is no new/create intake route, no deadlines, no evidence checklist, and no outcome model. |
| Recovery and disputes | Case tasks | scaffolded | Model and case association | Read-only task list inside case detail | None | No | Indirect | app/models/case_task.rb; app/views/case_records/_details.html.erb | Tasks exist only as data and seeded examples; no create or assignment workflow is available. |
| Growth and trust | Testimonial requests | partial | Model, tokenized public submission, show/edit/update/delete | Show, edit, update, delete only | Public testimonial submission page | No | Yes | app/controllers/testimonial_requests_controller.rb; app/controllers/testimonial_submissions_controller.rb; app/models/testimonial_request.rb; spec/requests/testimonial_submissions_spec.rb | Request follow-through works once a request exists, but operators cannot create requests in-product. |
| Growth and trust | Testimonial vault | partial | Model and authenticated review/update/delete flow | Index, show, edit, delete | Indirect through request submission | Partially | Yes | app/controllers/testimonials_controller.rb; app/views/testimonials/index.html.erb; spec/requests/record_details_spec.rb | Vault is usable as a list, but acquisition, permissioning, and marketing reuse are still shallow. |
| Admin and security | Accounts and workspaces | implemented | Multi-tenant account/workspace model and self-serve provisioning | Implicit via authentication and workspace slug routing | None | Yes | Yes | app/services/onboarding/provision_workspace.rb; app/models/workspace.rb; spec/requests/authentication_spec.rb | Good tenant skeleton, but still dependent on app-layer scoping rather than stronger isolation controls. |
| Admin and security | Roles | partial | Role model with permissions_jsonb and onboarding templates | None | None | No | Indirect | app/models/role.rb; app/services/onboarding/provision_workspace.rb; app/controllers/authenticated_controller.rb | Only owner/operator are seeded; there is no role management UI, no platform-admin split, and no record-level permissions. |
| Admin and security | Memberships | partial | Membership scoping, active membership selection, session storage | None | None | No | Indirect | app/models/membership.rb; app/controllers/authenticated_controller.rb; spec/requests/authentication_spec.rb | Memberships exist, but there is no invite, suspension review, or admin management workflow. |
| Admin and security | Public links | partial | Secure token generation and expiry checks | Generated for policy signatures and testimonial requests | Public token pages | Partially | Yes | app/models/action_link.rb; app/models/testimonial_request.rb; spec/models/public_token_security_spec.rb | Good MVP token primitive, but no hashed storage, rate limiting, link inventory view, or full revocation controls. |
| Admin and security | Ops and admin surfaces | misaligned_with_positioning | Sidekiq UI mount and integration readiness page | Yes | None | No | Partial | config/routes.rb; app/controllers/users/registrations_controller.rb; app/models/user.rb; app/views/settings/integrations/index.html.erb | Critical platform/admin boundary issue: self-serve tenant owners also satisfy the current Sidekiq access predicate. |

### Repo Mismatches Called Out Explicitly

- Evidence packets only pull customer-subject events instead of a true cross-record dispute story.
- There is no true proof-vault UI for attachments or messages despite the public positioning.
- There is no meaningful payment collection, reminder, retry, or customer portal workflow.
- The event taxonomy is too thin for disputes, refunds, cancellations, scope changes, and delivery proof.

## Repo-Based Gap Analysis

### Implemented But Thin

- Customers, jobs, and appointments are solid enough to support a small-service back office, but they do not yet answer the proof-defense question on their own.
- Policy templates and public signing are the most differentiated working area, but the lifecycle is still too narrow for a paid product.
- Invoice customization is useful, but the invoice workflow is still a document builder rather than a revenue workflow.

### Scaffolded But Not Usable

- Payments and payment attempts
- Recovery sequences
- Attachments
- Messages
- General integrations and webhook delivery handling
- Case tasks as an operator tool

### Missing Critical Flows

- Case creation and intake
- Invoice send/remind/collect/reconcile flow
- Customer-facing payment actions
- Proof ingestion and search
- Evidence-grade dispute export

### Misaligned With Positioning

- Marketing promise of a proof vault without proof-vault retrieval UX
- Billing and recovery positioning without payment collection or recovery execution
- Dispute-ready export promise without cross-record chronology or manifest
- Trust-and-security positioning while tenant owners can satisfy the Sidekiq access predicate

### Top 10 Gap List

1. There is no end-to-end dispute case workflow. Cases can be viewed and edited, but operators cannot open a case, define deadlines, gather required evidence, or track outcomes in-product.
2. Invoice handling stops at record creation. The app can generate an invoice shell, but it cannot send, remind, collect, retry, or explain the invoice state in a customer-safe way.
3. The proof-vault promise is not delivered. General attachments and messages exist as models, but operators cannot capture or retrieve them as part of a usable evidence workflow.
4. Evidence export is not yet dispute-grade. The packet is a printable customer summary, not a linked cross-record chronology with manifest, provenance, and chain-of-custody controls.
5. Payments and payment attempts are non-operational scaffolds. They inform the UI visually but do not support a revenue workflow.
6. Recovery queue is presentation without execution. Recovery sequences have statuses and metadata, but no creation, cadence, trigger, or stop/start engine.
7. Policy workflows are good enough to demonstrate the wedge but not yet good enough to sell it. Bundles, required-policy rules, lifecycle controls, and richer signer evidence are missing.
8. Admin and tenant boundaries are unsafe for paid beta. Tenant signups become system owners, and system owners can currently reach the Sidekiq UI.
9. The event/audit model is promising but not yet evidence-grade. Hashing exists, but chain integrity, attachment hashing, actor completeness, and immutable storage strategy are missing.
10. Onboarding to time-to-value is too manual. There are no imports, starter templates, or vertical bundles strong enough to justify paid beta for a busy service SMB.

### Workflow Breakdowns

#### No-show or deposit dispute

- Current state: Policies can be signed and an invoice can carry policy snapshots, but there is no case intake, no appointment-specific dispute checklist, no evidence manifest, and no dispute outcome model.
- Why it matters: This is one of the cleanest target use cases for Dossier's wedge. Today the product stores fragments of the story, but not the full story an operator needs under pressure.

#### Overdue invoice recovery

- Current state: Invoices display balances and logged attempts, and recovery sequences can be viewed, but there is no send/remind/retry engine, no customer payment path, and no linked operator follow-through.
- Why it matters: Paid customers will expect Dossier to reduce collection friction, not just describe that friction after the fact.

#### Scope change or service completion proof

- Current state: Jobs and appointments are usable, and policy templates exist, but there is no dedicated approval artifact flow for scope changes, delivery proof, or structured file capture.
- Why it matters: Operators need to prove the work changed and the customer accepted that change before the invoice fight starts.

#### Trust asset capture after delivery

- Current state: Testimonials can be stored and public submissions work, but there is no operator-side request creation flow and no tight integration with completed jobs or recovery-resistant proof.
- Why it matters: This is not a beta blocker, but it shows the same pattern: valuable records exist without a complete operator workflow.

### Direct Answers To Core Product Questions

#### What Workflows Create Immediate ROI?

- Open a dispute/no-show/refund case and instantly see the linked invoice, signed policy, appointment history, payment attempts, and operator timeline.
- Send and manage invoices with clear draft/sent/viewed/due/reminded/overdue/disputed states instead of a static invoice record.
- Capture and retrieve signer proof, files, and message evidence without manually stitching together screenshots and notes.

#### What Is Promised But Unsupported?

- Proof-vault retrieval across attachments and messages
- Billing-and-recovery execution with reminders, retries, and payment actions
- Dispute-ready evidence export with chronology, manifest, and chain of custody
- Operationally complete recovery queues and case workflows

#### What Blocks Someone From Paying Today?

- Critical admin-boundary flaw around /ops/sidekiq and default global owner assignment
- No end-to-end case intake or dispute workflow
- No real invoice send/remind/collect flow
- No usable proof ingestion and retrieval flow

#### What Is Tolerable For Beta Vs Launch-Blocking?

- Tolerable for beta:
  - Advanced dispatch optimization and route planning
  - Broad integration marketplace depth
  - General-ledger accounting replacement
  - Inventory, payroll, and ERP breadth
- Launch-blocking:
  - Unsafe platform-admin versus tenant-role separation
  - Missing privileged-user MFA and public-link governance
  - Missing case intake plus linked dispute context
  - Missing invoice-state workflow and payment action
  - Missing evidence-grade export and integrity controls

#### Where Does Continuity Break Today?

- The customer/job/appointment timeline is usable, but policy, invoice, payment, and case context do not resolve into one operator story.
- Policy acknowledgments can be captured, but they do not trigger or govern invoice, reminder, or dispute workflows.
- Payment and payment-attempt records exist, but they do not drive reminders, retries, or case escalation.
- Evidence packets summarize records, but they do not unify the cross-record chronology an operator needs under pressure.

## Competitor Matrix

| Product | Classification | CRM | Sched | Est/Policy | Invoice | Dispute | Proof | Auto | Portal | Report | Security | Weighted |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Dossier | Direct wedge attempt, but not yet beta-ready | 2 | 2 | 2 | 1 | 1 | 2 | 1 | 1 | 1 | 1 | 1.46 |
| Jobber | Direct competitor now | 4 | 4 | 4 | 4 | 1 | 2 | 4 | 4 | 3 | 3 | 3.1 |
| Housecall Pro | Direct competitor now | 4 | 4 | 4 | 5 | 1 | 2 | 4 | 4 | 4 | 3 | 3.28 |
| Workiz | Direct competitor now | 4 | 4 | 3 | 4 | 1 | 1 | 4 | 2 | 3 | 3 | 2.68 |
| HoneyBook | Adjacent but strong in approvals and client experience | 3 | 2 | 5 | 4 | 2 | 2 | 4 | 4 | 2 | 3 | 3.12 |
| QuickBooks | Adjacent because of billing gravity | 2 | 0 | 3 | 5 | 2 | 1 | 3 | 2 | 4 | 4 | 2.52 |
| Stripe Radar | Adjacent but stronger in the exact dispute-prevention subproblem | 0 | 0 | 0 | 1 | 4 | 3 | 5 | 0 | 3 | 5 | 2.08 |
| Stripe Smart Disputes | Adjacent but stronger in the exact dispute-response subproblem | 0 | 0 | 0 | 1 | 5 | 4 | 4 | 0 | 2 | 5 | 2.28 |
| ServiceTitan | Stronger now because of breadth and operational maturity | 5 | 5 | 4 | 5 | 2 | 3 | 4 | 4 | 5 | 4 | 3.86 |

### Competitive Ranking

| Product | Classification | Weighted Score | Assessment |
| --- | --- | --- | --- |
| ServiceTitan | Stronger now because of breadth and operational maturity | 3.86 | Operational giant for the trades. It wins on dispatch, reporting, and breadth, but that is precisely why Dossier should not chase it feature-for-feature. |
| Housecall Pro | Direct competitor now | 3.28 | The strongest small-team packaged alternative for home-service workflows, but still not built around evidence-grade dispute response. |
| HoneyBook | Adjacent but strong in approvals and client experience | 3.12 | Very strong on proposals, contracts, client portal, and automation for service-style independents; not built for operational recovery queues or dispute packets. |
| Jobber | Direct competitor now | 3.1 | Very strong service-ops baseline with client hub, online booking, payments, reminders, and flexible permissions; weak on dedicated dispute/evidence workflows. |
| Workiz | Direct competitor now | 2.68 | Strong dispatching and automations for service teams, but lighter on portal depth and proof/evidence differentiation. |
| QuickBooks | Adjacent because of billing gravity | 2.52 | Billing and reporting heavyweight; it matters because many SMBs already trust it for money, not because it owns the proof/policy wedge. |
| Stripe Smart Disputes | Adjacent but stronger in the exact dispute-response subproblem | 2.28 | Not a service-ops suite, but it currently does the automated dispute response piece far better than Dossier. |
| Stripe Radar | Adjacent but stronger in the exact dispute-prevention subproblem | 2.08 | Not a Dossier replacement, but a serious benchmark for automated fraud and dispute prevention. |
| Dossier | Direct wedge attempt, but not yet beta-ready | 1.46 | Only product in the set explicitly aimed at proof, policy, and payment defense for service SMBs, but current execution stops before the painful workflows become usable. |

### Narrative Findings

- The direct competitive pressure today comes from Jobber, Housecall Pro, and Workiz because they already solve more of the day-to-day service workflow than Dossier does.
- HoneyBook is an adjacent but important benchmark because it proves service SMBs will pay for smooth approvals, contracts, client portal, and automation when the workflow feels complete.
- QuickBooks owns money credibility, not the service-ops wedge. Dossier should integrate toward that gravity, not try to replace it.
- Stripe Radar and Smart Disputes are not horizontal competitors, but they are the clearest proof that automated dispute prevention and response can be productized with much higher rigor than Dossier currently offers.
- ServiceTitan is broader, deeper, and safer at scale, but it is not the right product to imitate. The winning move is not to become smaller ServiceTitan; it is to become the best proof-and-protection layer for the smaller operators ServiceTitan often overshoots.

## Where Dossier Should Win And Not Compete

### Where Dossier Can Win

- Make the invoice, policy, job, appointment, payment, and dispute story readable in one place.
- Deliver a genuinely useful evidence packet that feels bank-ready or client-ready without operator cleanup.
- Own policy-to-payment continuity for deposits, no-shows, cancellations, scope changes, and service completion disputes.
- Be faster to value than broad field-service suites through imports, templates, and operator-friendly defaults.
- Make trust and proof operational, not decorative: signer evidence, reminders, event coverage, attachment hashing, and audit trails.

### Where Dossier Should Not Compete

- Do not chase advanced dispatch optimization, route planning, fleet, or workforce management.
- Do not replace QuickBooks or build general-ledger depth in the beta window.
- Do not become a generalized messaging suite or call center platform.
- Do not broaden into inventory, payroll, or ERP-style modules before the wedge is complete.

## What Must Change To Be Worth Paying For

- Dossier must become the easiest place to assemble a defendable story: what was promised, what was signed, what was delivered, what was billed, what was paid, and what is disputed.
- The product must stop forcing operators to mentally stitch together cases, invoices, policies, and payments across separate pages.
- It needs real evidence ingestion, richer event coverage, and a dispute packet an operator would trust without rewriting it in Google Docs.
- It must shorten time-to-value through imports, starter policies, and vertical templates so setup feels like protection, not paperwork.

### Dispute Clarity

- Add real case intake from invoice, job, appointment, and customer contexts.
- Introduce deadlines, owner assignment, checklisted evidence requirements, and structured outcomes.
- Show one plain-language case story: what happened, what policy applies, what is owed, what was attempted, and what still needs to happen.
- Export a bank- or client-ready packet directly from the case, not from a detached customer summary.

### Invoice Clarity

- Add a true line-item model and normalize balances, credits, deposits, and write-offs.
- Track send, view, remind, retry, dispute, and resolution states explicitly.
- Expose payment actions and retry/failure history so the invoice tells the truth about its current state.
- Present a plain-language invoice story for operators and customers: what was billed, why, what protects it, what remains due.

### Policy Workflows

- Support reusable policy bundles tied to common workflows such as booking, deposit, cancellation, no-show, scope change, and service completion.
- Add version supersession and required-policy rules so operators know which policy set must be acknowledged before work proceeds.
- Capture richer signer evidence including signer identity fields, timestamp provenance, IP, user agent, and document version.
- Provide resend, expire, revoke, and access-review controls through a proper operator workflow.

### Paid Worthiness

- Proof ingestion, unified timeline continuity, and high-confidence export are the features that justify a new software line item.
- Search across customer, invoice, policy, case, and proof records must exist before busy operators will trust Dossier under pressure.
- Vertical templates and automation starters are necessary to reduce setup drag and make the wedge understandable in the first session.

### Differentiation

- Position Dossier as the best proof, policy, and payment-defense layer for service SMBs.
- Integrate toward billing gravity and service-ops gravity rather than trying to replace QuickBooks, Jobber, Housecall Pro, or ServiceTitan.
- Win on cross-record clarity and dispute readiness, not on dispatch breadth.

### Security

- Tighten tenant isolation and admin boundaries before expanding beta access.
- Add MFA, session review, public-link governance, stronger event integrity, and operator-visible auditability.
- Do not market evidence-grade trust until the integrity and export controls actually support that claim.

## Security Upgrades Required For Multi-Tenant Scale

| Severity | Finding | Impact | Evidence | Recommended Fix |
| --- | --- | --- | --- | --- |
| P0 | Tenant owners can reach the Sidekiq UI | Platform-admin functionality is exposed to tenant users, breaking the most important admin boundary in a multi-tenant SaaS. | config/routes.rb; app/controllers/users/registrations_controller.rb; app/models/user.rb | Create a separate platform admin concept, remove tenant roles from ops routing, and explicitly gate /ops/sidekiq to internal platform administrators only. |
| P0 | Global system_role conflates tenant privilege and platform privilege | Privilege semantics are ambiguous and vulnerable to future access-control mistakes far beyond Sidekiq. | app/models/user.rb; app/controllers/users/registrations_controller.rb; app/services/onboarding/provision_workspace.rb | Reserve global roles for internal operators only, move tenant authority entirely into membership-scoped roles, and add explicit invite/admin flows. |
| P1 | Public link controls are too light for evidence-grade workflows | This weakens link governance and makes public-link incidents harder to investigate and contain. | app/models/action_link.rb; app/controllers/action_links_controller.rb; app/models/testimonial_request.rb | Store hashed lookup tokens, add throttling and anomaly logging, expose operator link inventory, and support revoke/resend/rotate controls. |
| P1 | Event and evidence integrity are not strong enough for Dossier's stated wedge | Dossier can claim append-oriented history, but not a high-confidence evidentiary story suitable for strict disputes or regulated review. | app/services/event_writer.rb; app/models/event.rb; app/services/evidence_packets/assembler.rb | Add a chained immutable event strategy, attachment digests, export manifests, actor provenance fields, and explicit edit/delete audit events. |
| P1 | Authorization is workspace-scoped but not resource-aware | The app is serviceable for MVP, but it will be brittle as the record model and user types become more complex. | app/controllers/authenticated_controller.rb; app/policies/application_policy.rb; spec/requests/workspace_authorization_spec.rb | Introduce resource-aware policy objects/scopes and define least-privilege access patterns per workflow. |
| P1 | Authentication posture lacks paid-beta controls | A compromised operator account could expose high-value customer, invoice, and proof records with limited compensating controls. | app/models/user.rb; config/initializers/session_store.rb; spec/config/security_configuration_spec.rb | Require MFA for owners/admin staff, add session visibility and forced logout controls, and review lockout/timeout posture. |
| P1 | Role and membership administration are operationally incomplete | Customers with small teams cannot safely delegate financial, policy, or evidence work without either overgranting or avoiding the product. | app/services/onboarding/provision_workspace.rb; app/models/membership.rb; app/models/role.rb | Ship invite flows, custom roles, prebuilt least-privilege templates, and role-change audit trails. |
| P1 | Webhook and integration security are not ready for production use | Provider integrations cannot be trusted as a core beta workflow until validation, replay protection, and observability exist. | app/models/integration.rb; app/models/webhook_delivery.rb; app/views/settings/integrations/index.html.erb | Implement encrypted credentials, provider signature verification, replay protection, and delivery review tooling before enabling real integrations. |
| P2 | Audit entries are not operator-visible | The data is helpful for engineers and support, but not yet useful to customers who need operational accountability. | app/controllers/authenticated_controller.rb; db/schema.rb | Expose filterable audit views and define retention/export policy before enterprise-facing claims. |

### P0 Fixes

- Split platform admins from tenant owners and immediately lock /ops/sidekiq to internal admins only.
- Stop assigning self-serve customers a global owner role.
- Require MFA for privileged users and add session review and forced logout controls.

### P1 Hardening

- Hash and rotate public-link tokens, add throttling, and expose revoke/resend/access-review controls.
- Introduce a stronger evidence-integrity model: chained event digests, attachment hashing, and export manifests.
- Move authorization toward resource-aware policy scopes and clearer least-privilege defaults.
- Define webhook signature verification, secret encryption, and replay protection before enabling real provider integrations.

### Scalable Control Model

- Use global roles only for internal platform staff. Tenant authority should live entirely in workspace memberships and membership-scoped roles.
- Treat every sensitive workflow as least-privilege by default: billing, policy administration, case management, exports, and team management should be separately grantable.
- Adopt resource-aware authorization scopes so access is evaluated against the record, workspace, and action, not only coarse module permissions.
- Make the event ledger append-only in practice with explicit edit/delete audit events, actor provenance, and integrity metadata for exported evidence.
- Harden public entry points with hashed tokens, revocation, throttling, access logging, and operator-visible inventories for active links.

### Recommended Admin Boundary Model

- Platform admin: internal-only role that can access ops surfaces, background-job tooling, support tooling, and platform-wide diagnostics.
- Workspace owner: highest tenant role for billing, team administration, policies, and disputes inside one workspace only.
- Workspace manager or operator: delegated tenant roles with explicit least-privilege bundles for invoicing, policies, cases, and proof management.
- Public actor: token-bound customer access limited to the specific invoice, policy, request, or portal artifact intended by the link.

### Beta Launch Blockers

- Remove tenant access to /ops/sidekiq and any similar ops/admin surfaces.
- Replace default global owner signup behavior with membership-scoped tenant roles.
- Require MFA and session governance for privileged users.
- Ship case intake plus linked dispute context.
- Ship invoice send/remind/payment-state workflow and at least one customer payment action.
- Ship evidence-grade export with stronger provenance and integrity metadata.

## Paid-Beta Readiness And Pricing Direction

### Paid-Beta Success Definition

- An operator can open a case from an invoice, job, appointment, or customer record and see the full policy/payment/work history in one view.
- An invoice can move through clear operator-visible states: drafted, sent, viewed, due, reminded, partially paid, overdue, disputed, resolved, or written off.
- Policy acknowledgments can be required, tracked, retrieved, and attached to the invoice and case narrative without manual stitching.
- The evidence packet exported from Dossier is strong enough that an owner would actually send it to a customer, bank, or processor with minimal cleanup.
- Admin and tenant boundaries are tight enough that a small business can trust teammates in the app without exposing platform-level controls.

### Minimum Feature Threshold

- Case intake, case ownership, due dates, and linked evidence checklist
- Invoice line items, invoice send/remind states, and customer payment action
- Proof ingestion for files plus timeline coverage for key dispute events
- Policy bundles and richer signer evidence
- Search across customer, invoice, policy, case, and proof

### Minimum Security Threshold

- Separate platform admin and tenant roles
- No tenant access to Sidekiq or other ops surfaces
- MFA for privileged users
- Public-link hardening with revoke/rotate controls and access logging
- Evidence manifest and stronger audit trail

### Acceptable Known Gaps

- Advanced dispatching and route optimization
- General-ledger accounting depth
- Broad integration marketplace
- Large-scale contact center and messaging suite
- Inventory, payroll, and ERP-style breadth

### Recommended Beta Cohort

- 8 to 15 service SMBs
- 1 to 20 employees
- Home services, studios, medspa/wellness, photography, or small professional services
- Businesses that already use deposits, cancellations, or milestone billing and have felt payment or dispute pain in the last 12 months

### Pricing And Packaging Direction

- Workspace-based pricing: Strong fit for the beta because the product value is felt at the workspace level and avoids punishing collaboration.
- Workflow-volume pricing: Useful later for overages, but risky as the primary beta model because customers will resent being charged more when payment pain rises.
- Seat plus workspace hybrid: Best long-term structure if the base remains workspace-led and seats stay bundled up to a sensible threshold.
- Recommendation: Use a workspace-based beta package with included seats and workflow guardrails, then add seat overages only for larger teams. Do not lead with pure per-seat pricing.

### Onboarding And Migration Risk

- Time-to-first-value will be poor without customer, appointment/job, and open-invoice import.
- Operators need prebuilt policy bundles and vertical templates or setup will feel like document work, not product value.
- Sample data and starter automations will reduce blank-state anxiety and speed understanding of the wedge.

## 90-Day Roadmap With P0 / P1 / P2

| Priority | Title | Why It Matters | Workflow Unblocked | Dependencies | Repo Touchpoints | Risk | Beta Value |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P0 | Split platform admin from tenant authority and lock down ops surfaces | This closes the most serious launch blocker and removes tenant visibility into platform operations. | Safe multi-tenant beta operation and delegated tenant administration. | None; this should happen before any external beta access expansion. | config/routes.rb; app/models/user.rb; app/controllers/users/registrations_controller.rb; app/services/onboarding/provision_workspace.rb | High | Required |
| P0 | Add privileged-user MFA, session review, and public-link controls | Dossier cannot sell trust and evidence integrity while privileged access and public links remain lightly governed. | Safer owner/admin collaboration and safer customer-facing signature/request links. | Platform-admin split to define who is privileged. | app/models/user.rb; config/initializers/session_store.rb; app/models/action_link.rb; app/controllers/action_links_controller.rb | High | Required |
| P0 | Ship case intake v1 with linked customer, invoice, job, policy, and payment context | This is the first workflow where Dossier can genuinely earn money on the wedge instead of just storing fragments. | Open a dispute/no-show/refund case and manage it from start to finish. | Route/controller expansion, stronger event coverage, and at least minimal payment-state linkage. | config/routes.rb; app/controllers/case_records_controller.rb; app/models/case_record.rb; app/models/case_task.rb | Medium | Very high |
| P1 | Rebuild invoices around operator clarity and payment reality | Current invoices look complete but do not behave like a billing workflow. | Draft, send, track, remind, collect, and explain invoice state with a single operator story. | Line item model, send/remind events, customer payment action, and payment-state normalization. | app/models/invoice.rb; app/controllers/invoices_controller.rb; app/views/invoices/*; new invoice-related migrations | High | Very high |
| P1 | Turn policy acknowledgments into reusable policy workflows | Policies are one of Dossier's strongest early differentiators, but the current flow is too narrow and too manual. | Require the right policy bundle by workflow, capture stronger signer evidence, and manage lifecycle states safely. | Public-link controls and richer event taxonomy. | app/controllers/settings/policies_controller.rb; app/models/policy_template.rb; app/models/policy_acknowledgment.rb; app/views/action_links/show.html.erb | Medium | High |
| P1 | Ship proof ingestion and retrieval | Without actual files, notes, and message capture, the core wedge remains marketing language. | Attach proof to the customer/job/invoice/case record and retrieve it under pressure. | Attachment/message UI, storage access rules, search surface, and evidence manifest design. | app/models/attachment.rb; app/models/message.rb; new controllers and views; app/services/evidence_packets/assembler.rb | Medium | High |
| P1 | Upgrade evidence export to a bank- and client-ready packet | The packet is the most tangible expression of the wedge and the easiest way for customers to feel ROI. | Export a dispute-ready narrative with manifest, chronology, policy proof, payment proof, and attachments. | Case intake, proof ingestion, stronger event coverage, and integrity metadata. | app/services/evidence_packets/assembler.rb; app/controllers/evidence_packets_controller.rb; app/views/evidence_packets/*; app/services/event_writer.rb | Medium | Very high |
| P2 | Add a narrow customer portal for invoices, policies, requests, and dispute evidence | Portal continuity lowers operator back-and-forth and makes Dossier feel like a system instead of a set of admin pages. | Customers can review, pay, sign, and respond from one controlled experience. | Invoice and policy workflow completion plus public-link hardening. | new portal controllers/views; app/controllers/action_links_controller.rb; invoice and policy flows | Medium | High |
| P2 | Reduce onboarding drag with imports, policy bundles, vertical templates, and starter automations | Busy service SMBs will not tolerate heavy setup for a new category tool. | Reach first value quickly after signup and understand the wedge without manual system design. | Define the canonical beta workflows first. | onboarding services, seeds/templates, settings surfaces, import services | Low | High |

### Future Product Surface

#### Cases

- Create intake flow
- Task ownership
- Deadlines
- Evidence requirements
- Resolution outcomes

#### Invoices

- Line item model
- Payment-state model
- Reminder workflow states
- Customer-facing payment actions
- Richer ledger events

#### Policies

- Bundles
- Required policy rules
- Signer evidence fields
- Resend / expire / revoke behavior
- Version lifecycle

#### Portal

- Customer-facing record view for invoices
- Customer-facing record view for policies
- Customer-facing record view for requests
- Customer-facing record view for dispute evidence

#### Security / Admin

- MFA
- Stronger role segmentation
- Audit-log visibility
- Public-link controls
- Enterprise-ready auth boundaries


## Beta Readiness Gate

- Security blocker status: not ready today.
- Core workflow completeness: not ready today.
- Evidence integrity readiness: not ready today.
- Customer value clarity: wedge is clear, workflow is not.
- Onboarding friction: too high today.
- Packaging clarity: direction is clear enough to shape beta pricing after core workflows ship.

**Final Gate:** `launch_only_if_specific_p0s_and_core_workflows_are_completed`

## Appendix A Repo Evidence Index

| File Path | Object Type | Object Name | Short Explanation | Workflow State | Confidence |
| --- | --- | --- | --- | --- | --- |
| docs/PRD.md | doc | PRD | Positions Dossier around evidence export, payment recovery, and policy workflows. | implemented | 0.95 |
| app/controllers/home_controller.rb | controller | HomeController | Markets Dossier as proof, policy, and payment defense despite thinner product depth. | misaligned_with_positioning | 0.98 |
| app/controllers/customers_controller.rb | controller | CustomersController | Full CRUD with workspace scoping and event write on create. | implemented | 0.98 |
| spec/requests/customers_spec.rb | spec | Customers request spec | Verifies customer create, show, update, and destroy behavior. | implemented | 0.92 |
| app/controllers/jobs_controller.rb | controller | JobsController | Full CRUD and customer linkage for jobs. | implemented | 0.95 |
| app/controllers/appointments_controller.rb | controller | AppointmentsController | Calendar loading and CRUD flow for appointments. | implemented | 0.96 |
| spec/requests/appointments_spec.rb | spec | Appointments request spec | Covers appointment requests and calendar behavior. | implemented | 0.9 |
| app/controllers/invoices_controller.rb | controller | InvoicesController | Invoice CRUD with policy snapshot sync but no send or collection workflow. | partial | 0.99 |
| app/models/invoice.rb | model | Invoice | Shows number assignment and policy snapshot behavior without line item or send-state models. | partial | 0.99 |
| app/models/payment.rb | model | Payment | Payment record exists without collection, reconciliation, or refund workflow. | scaffolded | 0.97 |
| app/models/payment_attempt.rb | model | PaymentAttempt | Attempt record exists without retry engine or provider ingestion. | scaffolded | 0.97 |
| app/services/evidence_packets/assembler.rb | service | EvidencePackets::Assembler | Builds a customer summary packet but only includes customer-subject events. | misaligned_with_positioning | 0.99 |
| app/models/attachment.rb | model | Attachment | Polymorphic proof model exists with no UI or retrieval workflow. | scaffolded | 0.99 |
| app/models/message.rb | model | Message | Communication model exists with no operator inbox or send/import flow. | scaffolded | 0.99 |
| app/controllers/settings/policies_controller.rb | controller | PoliciesController | Policy CRUD and signature request flow are genuinely usable today. | implemented | 0.98 |
| app/models/policy_template.rb | model | PolicyTemplate | Supports PDF source documents and content modes. | implemented | 0.96 |
| app/models/policy_acknowledgment.rb | model | PolicyAcknowledgment | Carries signer metadata and policy snapshot but has a narrow lifecycle. | partial | 0.97 |
| app/controllers/action_links_controller.rb | controller | ActionLinksController | Public sign and complete flow exists, but operator controls are shallow. | partial | 0.97 |
| app/services/action_links/completer.rb | service | ActionLinks::Completer | Writes completion events and signer details for supported actions. | partial | 0.95 |
| app/controllers/recovery_sequences_controller.rb | controller | RecoverySequencesController | Queue is editable but cannot be created or executed from the product. | scaffolded | 0.99 |
| app/models/recovery_sequence.rb | model | RecoverySequence | Status-only model without automation behavior. | scaffolded | 0.98 |
| app/controllers/case_records_controller.rb | controller | CaseRecordsController | Cases can be viewed and edited but not created in-product. | partial | 0.99 |
| app/models/case_task.rb | model | CaseTask | Task data model exists but no create or assignment UI is present. | scaffolded | 0.98 |
| app/controllers/testimonial_requests_controller.rb | controller | TestimonialRequestsController | Request maintenance exists without operator-side request creation. | partial | 0.98 |
| app/controllers/testimonial_submissions_controller.rb | controller | TestimonialSubmissionsController | Public submission flow is real and writes testimonial events. | partial | 0.95 |
| app/controllers/settings/integrations_controller.rb | controller | IntegrationsController | Integration screen is readiness-only and clearly non-operational. | scaffolded | 0.98 |
| config/routes.rb | routing | Route map | Confirms missing new/create routes for cases, recovery sequences, and testimonial requests; mounts Sidekiq for owner/admin users. | misaligned_with_positioning | 1.0 |
| app/controllers/users/registrations_controller.rb | controller | RegistrationsController | Self-serve signup assigns every new user system_role owner. | misaligned_with_positioning | 1.0 |
| app/services/onboarding/provision_workspace.rb | service | Onboarding::ProvisionWorkspace | Creates only owner/operator roles and auto-activates owner membership. | partial | 0.99 |
| app/models/user.rb | model | User | Global system_role is used for both tenant and ops-style privileges. | misaligned_with_positioning | 1.0 |
| app/controllers/authenticated_controller.rb | controller | AuthenticatedController | App-wide workspace scoping is controller-based and permission checks are boolean, not record-aware. | partial | 0.99 |
| config/initializers/session_store.rb | config | Session store | Hardened basics are present, but no MFA, session review, or stricter tenant controls exist. | partial | 0.94 |
| config/initializers/content_security_policy.rb | config | CSP | Reasonable CSP baseline is present and covered by tests. | implemented | 0.92 |
| spec/models/public_token_security_spec.rb | spec | Public token security | Confirms generated public tokens are present and non-trivial in length. | implemented | 0.92 |
| spec/requests/security_headers_spec.rb | spec | Security headers | Confirms CSP header is sent. | implemented | 0.9 |
| spec/system/recovery_sequence_modals_spec.rb | spec | Recovery sequence modal system spec | Current failing example means the suite is not green. | partial | 1.0 |

## Appendix B Competitor Source Index

| Product | Type | Title | URL | Used For |
| --- | --- | --- | --- | --- |
| Jobber | Pricing | Jobber pricing | https://www.getjobber.com/pricing/ | Plan structure, reminders, payments, automations, user tiers |
| Jobber | Product | Client Hub | https://www.getjobber.com/features/client-hub/ | Portal, quote approval, payments, appointment visibility |
| Jobber | Product | Collect requests and bookings | https://www.getjobber.com/features/collect-requests-and-bookings/ | Lead intake and online booking |
| Jobber | Help | Client Hub settings | https://help.getjobber.com/hc/en-us/articles/115009571307-Client-Hub | Signatures, request changes, secure email-based access |
| Jobber | Help | User permissions | https://help.getjobber.com/hc/en-us/articles/115009568687 | Preset and custom permissions, admin boundaries |
| Housecall Pro | Pricing | Housecall Pro pricing | https://www.housecallpro.com/pricing/ | Scheduling, quotes, invoices, payments, portal, reporting |
| Housecall Pro | Product | Customer Portal | https://www.housecallpro.com/features/customer-portal/ | Portal, estimate approval, online payment, reminders |
| Housecall Pro | Help | Team member roles and permissions | https://help.housecallpro.com/en/articles/1073431-employee-roles-permissions-explained | Granular team permissions |
| Housecall Pro | Help | Protect your account with 2FA | https://help.housecallpro.com/en/articles/8536911-protect-your-account-with-two-factor-authentication | Privileged login control |
| Workiz | Pricing | Workiz pricing plans | https://www.workiz.com/pricing-plans/ | Scheduling, automations, invoicing, payments, client portal, plan tiers |
| Workiz | Product | Workiz features | https://www.workiz.com/features/ | Dispatching, invoicing, estimates, online booking |
| Workiz | Product | Automations | https://www.workiz.com/features/automations/ | Reminder and review automation, unpaid-invoice follow-ups |
| Workiz | Help | Online Booking FAQ | https://help.workiz.com/hc/en-us/articles/39655104379921-Online-Booking-FAQ | Deposits and online booking behavior |
| Workiz | Help | Customizing team roles and permissions | https://help.workiz.com/hc/en-us/articles/18055878133521-Customizing-team-roles-and-permissions | Custom roles and permissions |
| HoneyBook | Pricing | HoneyBook pricing | https://www.honeybook.com/pricing | Plans, client portal, proposals, contracts, payments, dispute support |
| HoneyBook | Help | Membership plans | https://help.honeybook.com/en/articles/2418282-your-honeybook-membership | Automation, SMS reminders, team limits, reports |
| HoneyBook | Help | Roles and permissions | https://help.honeybook.com/en/articles/2209044-about-team-member-roles-and-permissions-in-honeybook | Role model and admin boundaries |
| HoneyBook | Help | Client portal visibility | https://help.honeybook.com/en/articles/6428603-your-clients-experience-with-the-client-portal | Files, messages, payments, shared details |
| HoneyBook | Help | 2-step verification login | https://help.honeybook.com/en/articles/5872659-2-step-verification-login/ | Authentication hardening |
| QuickBooks | Pricing | QuickBooks pricing | https://quickbooks.intuit.com/pricing | Pricing tiers and invoicing/reporting availability |
| QuickBooks | Product | Payments invoicing | https://quickbooks.intuit.com/payments/invoicing/ | Recurring payments, reminders, deposits, payment methods |
| QuickBooks | Product | Estimates and proposals | https://quickbooks.intuit.com/accounting/estimates-proposals/ | Deposits through secure portal and estimate conversion |
| QuickBooks | Help | User roles and access rights | https://quickbooks.intuit.com/learn-support/en-us/help-article/access-permissions/user-roles-access-rights-quickbooks-online/L66POfRrI_US_en_US | Role tiers and custom roles |
| QuickBooks | Help | Audit log | https://quickbooks.intuit.com/learn-support/en-us/help-articles/learn-about-the-audit-log/00/262225 | Audit trail and admin access |
| QuickBooks | Help | Intuit MFA / 2-step verification | https://quickbooks.intuit.com/learn-support/en-us/help-articles/verify-your-account-with-multi-factor-authentication/00/261914 | MFA and authenticator support |
| Stripe Radar | Pricing | Radar pricing | https://stripe.com/us/radar/pricing | Fraud screening, dispute prevention, Smart Disputes pricing |
| Stripe Radar | Product | Radar overview | https://stripe.com/us/radar | Fraud detection, rules, analytics, dispute prevention |
| Stripe | Product | Dispute management | https://stripe.com/us/radar/dispute-management | End-to-end dispute automation and Smart Disputes positioning |
| Stripe | Docs | Smart Disputes | https://docs.stripe.com/disputes/get-started/smart-disputes | Automatic evidence packet creation and submission |
| Stripe | Docs | Disputes | https://docs.stripe.com/disputes | Dispute lifecycle and automation surface |
| ServiceTitan | Pricing | ServiceTitan pricing | https://www.servicetitan.com/pricing | Packages, per-technician pricing, breadth |
| ServiceTitan | Product | All features | https://www.servicetitan.com/features | Dispatch, estimates, forms, client portal, reporting, APIs |
| ServiceTitan | Security | ServiceTitan trust center | https://security.servicetitan.com/ | Security program and trust center posture |
| ServiceTitan | Security | MFA blog | https://www.servicetitan.com/blog/servicetitan-mfa-data-security | MFA emphasis for account protection |

## Appendix C Scoring Rubric

| Score | Meaning |
| --- | --- |
| 0 | Absent |
| 1 | Minimal or very fragmented |
| 2 | Basic but limited |
| 3 | Solid core workflow |
| 4 | Strong and mature |
| 5 | Category-leading for this use case |

### Category Weights

| Category | Weight |
| --- | --- |
| Client Intake / CRM | 0.08 |
| Scheduling / Job Flow | 0.08 |
| Estimates / Approvals / Policy | 0.14 |
| Invoicing / Payments / Collections | 0.14 |
| Dispute Prevention / Response | 0.16 |
| Proof Capture / Evidence | 0.16 |
| Automation / Triggers | 0.08 |
| Portal / Self-Serve | 0.06 |
| Reporting / Visibility | 0.04 |
| Permissions / Security | 0.06 |

## Appendix D Security Findings Register

### P0 - Tenant owners can reach the Sidekiq UI

- Finding: The Sidekiq web UI is mounted for any signed-in user whose global system_role is owner or admin. Self-serve signup provisions new tenant users as owner, so a tenant owner satisfies the current predicate for /ops/sidekiq.
- Impact: Platform-admin functionality is exposed to tenant users, breaking the most important admin boundary in a multi-tenant SaaS.
- Evidence: config/routes.rb; app/controllers/users/registrations_controller.rb; app/models/user.rb
- Recommended fix: Create a separate platform admin concept, remove tenant roles from ops routing, and explicitly gate /ops/sidekiq to internal platform administrators only.

### P0 - Global system_role conflates tenant privilege and platform privilege

- Finding: User.system_role is used globally while tenant permissions are also handled through Membership and Role. Signup sets system_role owner by default for every new self-serve tenant.
- Impact: Privilege semantics are ambiguous and vulnerable to future access-control mistakes far beyond Sidekiq.
- Evidence: app/models/user.rb; app/controllers/users/registrations_controller.rb; app/services/onboarding/provision_workspace.rb
- Recommended fix: Reserve global roles for internal operators only, move tenant authority entirely into membership-scoped roles, and add explicit invite/admin flows.

### P1 - Public link controls are too light for evidence-grade workflows

- Finding: Tokens are securely generated and expiry exists, but token values are stored in plaintext, link access is not rate-limited in-app, and operators lack a usable inventory of active, viewed, expired, and revoked links.
- Impact: This weakens link governance and makes public-link incidents harder to investigate and contain.
- Evidence: app/models/action_link.rb; app/controllers/action_links_controller.rb; app/models/testimonial_request.rb
- Recommended fix: Store hashed lookup tokens, add throttling and anomaly logging, expose operator link inventory, and support revoke/resend/rotate controls.

### P1 - Event and evidence integrity are not strong enough for Dossier's stated wedge

- Finding: Events carry a SHA-256 digest but not a prior-event chain, not a full provenance envelope, and not attachment-level integrity data. Evidence packets also lack manifest and chain-of-custody metadata.
- Impact: Dossier can claim append-oriented history, but not a high-confidence evidentiary story suitable for strict disputes or regulated review.
- Evidence: app/services/event_writer.rb; app/models/event.rb; app/services/evidence_packets/assembler.rb
- Recommended fix: Add a chained immutable event strategy, attachment digests, export manifests, actor provenance fields, and explicit edit/delete audit events.

### P1 - Authorization is workspace-scoped but not resource-aware

- Finding: Controllers consistently scope through current_workspace, which is good, but authorization is driven by coarse permission booleans rather than record-aware policies or scoped queries.
- Impact: The app is serviceable for MVP, but it will be brittle as the record model and user types become more complex.
- Evidence: app/controllers/authenticated_controller.rb; app/policies/application_policy.rb; spec/requests/workspace_authorization_spec.rb
- Recommended fix: Introduce resource-aware policy objects/scopes and define least-privilege access patterns per workflow.

### P1 - Authentication posture lacks paid-beta controls

- Finding: Devise uses database auth with recoverable/rememberable/validatable, but there is no MFA requirement, no timeoutable/lockable usage, and no session/device review surface.
- Impact: A compromised operator account could expose high-value customer, invoice, and proof records with limited compensating controls.
- Evidence: app/models/user.rb; config/initializers/session_store.rb; spec/config/security_configuration_spec.rb
- Recommended fix: Require MFA for owners/admin staff, add session visibility and forced logout controls, and review lockout/timeout posture.

### P1 - Role and membership administration are operationally incomplete

- Finding: Only owner/operator are provisioned by default, and there is no UI for custom roles, invites, approval, or delegated admin boundaries.
- Impact: Customers with small teams cannot safely delegate financial, policy, or evidence work without either overgranting or avoiding the product.
- Evidence: app/services/onboarding/provision_workspace.rb; app/models/membership.rb; app/models/role.rb
- Recommended fix: Ship invite flows, custom roles, prebuilt least-privilege templates, and role-change audit trails.

### P1 - Webhook and integration security are not ready for production use

- Finding: Integrations and webhook deliveries exist mostly as scaffolds. There is no visible signature verification, secret management pattern, or operator review flow.
- Impact: Provider integrations cannot be trusted as a core beta workflow until validation, replay protection, and observability exist.
- Evidence: app/models/integration.rb; app/models/webhook_delivery.rb; app/views/settings/integrations/index.html.erb
- Recommended fix: Implement encrypted credentials, provider signature verification, replay protection, and delivery review tooling before enabling real integrations.

### P2 - Audit entries are not operator-visible

- Finding: Audit entries are written in many flows, but the product provides no admin-facing audit review UI and no retention configuration.
- Impact: The data is helpful for engineers and support, but not yet useful to customers who need operational accountability.
- Evidence: app/controllers/authenticated_controller.rb; db/schema.rb
- Recommended fix: Expose filterable audit views and define retention/export policy before enterprise-facing claims.

## Appendix E Roadmap Dependency Map

1. Admin boundary split precedes every external beta expansion and any sensitive operator delegation.
2. MFA and public-link hardening should ship before heavier portal or signature workflows.
3. Case intake, proof ingestion, and invoice-state normalization must converge before evidence export v2.
4. Policy bundles and signer-evidence upgrades should land before a broader customer portal rollout.
5. Imports and vertical templates should follow the finalization of canonical beta workflows, not precede them.

