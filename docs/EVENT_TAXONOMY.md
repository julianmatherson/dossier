# Dossier Event Taxonomy

## Registered Events

- `inquiry_received`
- `quote_sent`
- `terms_acknowledged`
- `deposit_requested`
- `deposit_paid`
- `appointment_confirmed`
- `reminder_sent`
- `file_uploaded`
- `service_started`
- `service_completed`
- `customer_approval_received`
- `invoice_generated`
- `payment_failed`
- `invoice_overdue`
- `recovery_sequence_started`
- `recovery_sequence_stopped`
- `testimonial_requested`
- `testimonial_received`
- `case_opened`
- `evidence_exported`
- `ai_signal_detected`
- `ai_task_created`
- `ai_suggestion_approved`
- `ai_digest_completed`

## Rules

- Event names are stable once written
- Payloads should remain versioned
- Event writes are append-only
- Event subjects should map to the business record most useful in dispute review
- Action links should write events through `ActionLinks::Completer`
