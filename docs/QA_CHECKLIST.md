# Dossier QA Checklist

## Foundation

- App boots with PostgreSQL and Redis configured
- Authentication works and lands on the dashboard
- Workspace-specific routes do not leak records across tenants

## Core Records

- Customer creation works
- Job creation works
- Appointment creation works
- Dashboard counts reflect created records

## Ledger And Public Flows

- Action link page loads and completes successfully
- Timeline entries render on dashboard and customer/job pages
- Evidence packet page renders printable content
- Testimonial submission page saves feedback

## Recovery And Settings

- Recovery queue renders seeded sequences
- Policy templates appear in settings
- Integration readiness page lists provider slots
