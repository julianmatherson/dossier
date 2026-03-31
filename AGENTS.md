# Dossier Agent Guide

## Working Rules

- Read `docs/PRD.md`, `docs/ARCHITECTURE.md`, and `docs/EVENT_TAXONOMY.md` before changing behavior.
- Keep changes vertical and reviewable: schema, model, controller, view, docs, and tests together.
- Use reversible migrations only.
- Treat the event ledger as append-only.
- Scope all domain records to a workspace unless there is a clear reason not to.
- Prefer existing patterns in this repo over introducing a new abstraction.
- Update docs and seeds when a workflow changes.

## Verification

- Run `bundle exec rspec` for app behavior.
- Run `bundle exec rubocop` for style.
- Run `bundle exec brakeman` for a baseline security pass.
- Run `bin/rails db:prepare` when schema or seeds change.

## UI Rules

- Keep the brand aligned to the provided Dossier logo.
- Use custom SCSS only. Do not add Tailwind.
- Favor timeline-first layouts, clear status badges, and obvious next actions.
