# Dossier

Dossier is a Rails-first SaaS scaffold for service businesses that need a defensible record of approvals, payments, fulfillment, disputes, recovery work, and testimonials.

## Stack

- Rails 8.1
- PostgreSQL
- Redis + Sidekiq
- Devise authentication
- Hotwire with Importmap
- Custom SCSS with Sprockets
- RSpec + FactoryBot

## Setup

1. Install Ruby 3.4.4 and PostgreSQL.
2. Copy `.env.example` values into your shell or a local env manager.
3. Run `bundle install`.
4. Run `bin/rails db:prepare`.
5. Run `bin/rails db:seed`.
6. Start the app with `bin/dev`.
7. In a second shell, run `bundle exec sidekiq`.

## Demo Login

- Global owner: `owner@dossier-demo.com`
- Busy workspace owner: `admin@northstar-detail.com`
- Default password: `password123!`

Use `SEED_PROFILE=minimal` for a smaller dev dataset or `SEED_PROFILE=full` for the full demo world. Set `SEED_RESET=true` to clear the seeded demo domains before reseeding.

## Core Surfaces

- Marketing homepage and pricing page
- Authenticated dashboard
- Customers, jobs, appointments, invoices
- Recovery queue and case queue
- Policy and integration settings
- Public action-link completion page
- Public testimonial submission page
- Printable evidence packet view

## Commands

- `bundle exec rspec`
- `bundle exec rubocop`
- `bundle exec brakeman`
- `bin/rails db:prepare`
- `bin/rails db:seed`

## Notes

- The scaffold includes integration boundaries for Stripe, Twilio, Postmark, Google/Outlook, and Calendly, but not live provider credentials.
- PDF export is scaffolded as a printable HTML evidence packet view. A dedicated PDF adapter can be added once provider/tooling decisions are final.
