# Dossier Product Requirements

## Summary

Dossier is a multi-module operations platform for service-based small businesses. The MVP centers on a structured timeline of customer agreements, payments, fulfillment milestones, policy acknowledgments, disputes, and testimonials.

AI operations extends that model with workspace-scoped triage, suggestion review, internal task creation, and digest workflows. AI is meant to surface operator work, not replace trusted operational records or take customer-facing actions on its own.
Hosted AI access uses a workspace-provided API key, while local AI uses a workspace-configured endpoint. Dossier does not assume a shared platform model credential.

## Primary Users

- Owner-operators who need fast setup and clear ROI
- Ops managers who need accountability and status visibility
- Finance/admin operators who need invoice and recovery clarity

## Core Outcomes

- Operators can create and manage customers, jobs, and appointments
- Operators can capture structured events in a timeline
- Operators can send action links for approvals, deposits, and confirmations
- Operators can generate branded invoices with workspace-specific fields and policy terms
- Operators can export evidence packets
- Operators can run basic failed-payment and overdue-invoice recovery flows
- Operators can run AI triage and manual digest to turn workspace data or pasted notes into reviewable internal follow-up
- Operators can request and store testimonials

## V1 Scope

### Must Have

- Multi-tenant accounts, users, memberships, and roles
- Privileged admin controls with MFA, session visibility, and auditability for high-risk access
- Customer, job, appointment, invoice, invoice profile, payment, and event ledger records
- Policy templates, acknowledgments, and action links
- Confirmation, no-show, evidence export, and recovery scaffolds
- Testimonial request and vault scaffolds

### Should Have

- Scope-change approvals
- Cancellation and refund rules
- Customer portal improvements
- Revenue dashboard expansion

### Later

- Referrals
- AI case assist and deeper digest inputs for attachments, messages, and webhook payloads
- Deeper provider integrations
- Vertical templates
