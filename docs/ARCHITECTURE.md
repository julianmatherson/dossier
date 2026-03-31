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

### Work Records

- `Customer`
- `Job`
- `Appointment`
- `Attachment`
- `Message`
- `Event`
- `AuditEntry`

### Billing And Recovery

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

## Principles

- Every external signal becomes an internal event
- No hidden status transitions
- Tenant scoping everywhere
- Secure defaults for signed links and exports
- Integration logic stays behind adapters and services

## Current Scaffold Decisions

- Public action links and testimonial submissions are routed outside the authenticated workspace shell
- Evidence packets are printable HTML views first, with a future PDF adapter
- The Sidekiq web UI is mounted only for signed-in admin or owner users
