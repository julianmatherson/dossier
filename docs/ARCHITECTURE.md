# Dossier Architecture

## Runtime

- Rails 8.1 application server
- PostgreSQL primary datastore
- Redis for caching, Action Cable, and Sidekiq
- Devise authentication
- Hotwire + Importmap frontend
- Custom SCSS styling through Sprockets

## Bounded Contexts

### Account And Access

- `Account`
- `Workspace`
- `User`
- `Role`
- `Membership`

`User.system_role` is reserved for internal platform authority only. Workspace roles are enforced from `Role.permissions_jsonb`. The seeded `owner` role retains full access via `all: true`, while the seeded `operator` role is limited to customers, jobs, and appointments.

### Work Records

- `Customer`
- `Job`
- `Appointment`
- `Attachment`
- `Message`
- `Event`
- `AuditEntry`

### Billing And Recovery

- `InvoiceProfile`
- `Invoice`
- `Payment`
- `PaymentAttempt`
- `RecoverySequence`

### Proof And Policies

- `PolicyTemplate`
- `PolicyAcknowledgment`
- `ActionLink`
- `EvidencePackets::Assembler`

### Reputation Growth

- `TestimonialRequest`
- `Testimonial`

### Case Management

- `CaseRecord`
- `CaseTask`

### AI Operations

- `AiRun`
- `AiSuggestion`
- `AiProviderCredential`
- `Task`
- `Ai::ContextBuilder`
- `Ai::DigestJob`
- `Ai::TriageRunner`
- `Ai::DigestRunner`
- `Ai::SuggestionApplier`
- `Ai::Provider`

## Principles

- Every external signal becomes an internal event
- No hidden status transitions
- Tenant scoping everywhere
- Secure defaults for signed links and exports
- Integration logic stays behind adapters and services
- AI runs and suggestions stay workspace-scoped, auditable, and append-only in the event ledger

## Current Scaffold Decisions

- Public action links and testimonial submissions are routed outside the authenticated workspace shell
- Evidence packets are printable HTML views first, with a future PDF adapter
- Self-serve signup provisions a trialing account, workspace, and owner membership in one flow while leaving `system_role` at `member`
- Platform admins and workspace owners use MFA-gated privileged sessions with session visibility and forced logout controls
- Public action links store encrypted delivery tokens with hashed lookup digests, lifecycle state, and access logging
- The Sidekiq web UI is mounted only for signed-in platform admins
- AI settings live in `workspace.settings["ai"]`, but hosted provider API keys are stored per workspace in encrypted `AiProviderCredential` records instead of app-wide credentials
- Local AI uses a workspace-scoped OpenAI-compatible endpoint, keeping the provider boundary the same whether the model runs remotely or on the operator's machine
- Low-risk AI automation is limited to internal tasks by default
- The AI ops surface can queue full triage runs or manual digest runs from pasted notes and optional record context
