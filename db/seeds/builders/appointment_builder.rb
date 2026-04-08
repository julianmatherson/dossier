module DossierSeeds
  module Builders
    class AppointmentBuilder
      include Helpers::RecordHelpers

      def job!(bundle:, reference_number:, customer:, owner:, title:, status:, subtotal_cents:, deposit_amount_cents:, starts_on:, ends_on:, scope_summary:, created_at:, updated_at:)
        upsert_record!(
          bundle.workspace.jobs,
          { reference_number: reference_number },
          customer: customer,
          owner: owner,
          title: title,
          status: status,
          scope_summary: scope_summary,
          subtotal_cents: subtotal_cents,
          deposit_amount_cents: deposit_amount_cents,
          currency: "USD",
          starts_on: starts_on,
          ends_on: ends_on,
          created_at: created_at,
          updated_at: updated_at
        )
      end

      def appointment!(bundle:, job:, customer:, assigned_user:, starts_at:, ends_at:, status:, location:, notes:, confirmation_sent_at: nil, confirmed_at: nil, no_show_logged_at: nil, created_at: starts_at - 7.days, updated_at: ends_at || starts_at)
        upsert_record!(
          bundle.workspace.appointments,
          { job: job, customer: customer, starts_at: starts_at },
          assigned_user: assigned_user,
          ends_at: ends_at,
          status: status,
          location: location,
          notes: notes,
          confirmation_sent_at: confirmation_sent_at,
          confirmed_at: confirmed_at,
          no_show_logged_at: no_show_logged_at,
          created_at: created_at,
          updated_at: updated_at
        )
      end
    end
  end
end
