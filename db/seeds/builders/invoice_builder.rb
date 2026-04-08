module DossierSeeds
  module Builders
    class InvoiceBuilder
      include Helpers::RecordHelpers

      def invoice!(bundle:, number:, customer:, job:, status:, total_cents:, balance_cents:, issued_at:, due_on:, notes:, summary:, custom_fields:, paid_at: nil)
        invoice = upsert_record!(
          bundle.workspace.invoices,
          { number: number },
          customer: customer,
          job: job,
          status: status,
          total_cents: total_cents,
          balance_cents: balance_cents,
          issued_at: issued_at,
          due_on: due_on,
          paid_at: paid_at,
          notes: notes,
          summary: summary,
          custom_fields_jsonb: custom_fields,
          created_at: issued_at - 1.day,
          updated_at: paid_at || issued_at
        )
        invoice.ensure_custom_fields_from(bundle.invoice_profile)
        invoice.sync_policy_snapshot!
        invoice.save! if invoice.changed?
        apply_timestamps!(invoice, created_at: issued_at - 1.day, updated_at: paid_at || issued_at)
        invoice
      end

      def payment!(bundle:, provider_payment_id:, invoice:, amount_cents:, status:, provider:, paid_at: nil, failure_reason: nil)
        upsert_record!(
          bundle.workspace.payments,
          { provider_payment_id: provider_payment_id },
          invoice: invoice,
          provider: provider,
          amount_cents: amount_cents,
          status: status,
          paid_at: paid_at,
          failure_reason: failure_reason,
          created_at: paid_at || invoice.issued_at || Time.current,
          updated_at: paid_at || invoice.issued_at || Time.current
        )
      end

      def payment_attempt!(bundle:, provider_reference:, invoice:, payment:, attempted_at:, status:, failure_code: nil, failure_message: nil)
        upsert_record!(
          bundle.workspace.payment_attempts,
          { provider_reference: provider_reference },
          invoice: invoice,
          payment: payment,
          attempted_at: attempted_at,
          status: status,
          failure_code: failure_code,
          failure_message: failure_message,
          created_at: attempted_at,
          updated_at: attempted_at
        )
      end

      def recovery_sequence!(bundle:, sequence_type:, subject:, status:, started_at:, last_step_at:, stopped_at: nil, metadata_jsonb: {})
        upsert_record!(
          bundle.workspace.recovery_sequences,
          { sequence_type: sequence_type, subject: subject },
          status: status,
          started_at: started_at,
          last_step_at: last_step_at,
          stopped_at: stopped_at,
          metadata_jsonb: metadata_jsonb,
          created_at: started_at,
          updated_at: last_step_at || stopped_at || started_at
        )
      end
    end
  end
end
