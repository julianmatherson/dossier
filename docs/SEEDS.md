# Dossier Seeds

`db/seeds.rb` now delegates to `DossierSeeds::Bootstrap`, which builds a deterministic, rerunnable demo world with seeded roles, tenant boundaries, and one year of timeline activity.

## Profiles

- `SEED_PROFILE=full` seeds the full demo world: 8 organizations, 100+ clients, and a dense year of appointments, invoices, policies, testimonials, cases, and events.
- `SEED_PROFILE=minimal` seeds a smaller but still realistic slice of the world for fast local verification and the seed spec.
- `SEED_RESET=true` deletes the demo accounts and users for the selected profile before reseeding. This is only intended for the seeded demo domains.

## Demo Password

- Default password for demo users: `password123!`
- Override with `DOSSIER_DEMO_PASSWORD` if needed.

## Full Demo Organizations

- `Northstar Detail Co.` (`northstar-detail-hq`) - large auto-detailing workspace used for owner, manager, staff, viewer, invite, suspend, reset, no-show, dispute, and overdue-invoice demos.
- `Meridian Ink Collective` (`meridian-ink-studio`) - large tattoo and piercing workspace with heavier case, policy, and testimonial activity.
- `Hearthside Cleaning Co.` (`hearthside-field-ops`) - small cleaning-service team with recurring jobs and proof-friendly invoice history.
- `Elm & Emery Esthetics` (`elm-emery-studio`) - small esthetics studio with policy acknowledgments, bookings, and repeat-client flows.
- `Brightline Handyman Services` (`brightline-dispatch`) - small handyman team with field-work records, invoices, and suspended-user coverage.
- `Harborlight Photo Studio` (`harborlight-bookings`) - small photography team with gallery approvals, testimonials, and invoice follow-up.
- `Solo Canvas Coaching` (`solo-canvas-practice`) - solo consultant workspace with lighter but believable recurring work.
- `Oakroot Barber Studio` (`oakroot-chair-bookings`) - intentionally sparse solo workspace for low-volume and empty-state QA.

## Core Demo Accounts

- Global: `owner@dossier-demo.com` - `platform_admin` with memberships in every seeded workspace.
- Northstar owner: `admin@northstar-detail.com`
- Northstar manager: `manager@northstar-detail.com`
- Northstar staff: `staff@northstar-detail.com`
- Northstar limited viewer: `readonly@northstar-detail.com`
- Northstar invite flow: `invitee@northstar-detail.com`
- Northstar suspended access: `disabled@northstar-detail.com`
- Northstar password-reset demo: `reset@northstar-detail.com`
- Locked privileged account: `locked@dossier-demo.com`

The seed output prints every seeded user grouped by organization so local QA can log in without checking the database.

## Seeded QA Scenarios

- Healthy repeat-client journeys with older completed jobs plus current-month upcoming appointments.
- Lead pipeline records with inquiry and quote history but no completed billing yet.
- Signed policy plus no-show with retained deposit, open case, and rescheduled appointment.
- Paid invoice plus testimonial request and approved testimonial.
- Overdue invoice with failed payment attempt and active recovery sequence.
- Cancelled appointment with viewed policy link and confirmed reschedule.
- Dispute case with attachments, inbound messages, refund notes, and evidence-export activity.
- Archived clients with older paid jobs to give the timeline and reports real depth.

## Auth And Permission Mapping

- Workspace membership statuses seeded: `active`, `invited`, and `suspended`.
- Privileged MFA coverage exists for workspace owners and platform admins because that is how the current auth model behaves.
- Recoverable auth is available; `reset@northstar-detail.com` is seeded for password-reset UI checks.
- Confirmable email states are not seeded because Devise confirmable is not enabled.
- Customer portal users are not seeded because the current schema has no client-auth model.
- `readonly@northstar-detail.com` maps to the limited `viewer` role because the app supports area-level permissions, not true read-only write separation.
