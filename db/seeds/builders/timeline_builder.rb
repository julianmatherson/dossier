module DossierSeeds
  module Builders
    class TimelineBuilder
      include Helpers::RecordHelpers

      def message!(bundle:, external_id:, customer:, job:, action_link:, direction:, channel:, status:, body:, sent_at:, delivered_at: nil)
        upsert_record!(
          bundle.workspace.messages,
          { external_id: external_id },
          customer: customer,
          job: job,
          action_link: action_link,
          direction: direction,
          channel: channel,
          status: status,
          body: body,
          sent_at: sent_at,
          delivered_at: delivered_at,
          created_at: sent_at,
          updated_at: delivered_at || sent_at
        )
      end

      def attachment!(bundle:, attachable:, title:, attachment_kind:, file_key:, content_type:, byte_size:, uploaded_at:)
        upsert_record!(
          bundle.workspace.attachments,
          { attachable: attachable, title: title },
          attachment_kind: attachment_kind,
          file_key: file_key,
          content_type: content_type,
          byte_size: byte_size,
          uploaded_at: uploaded_at,
          created_at: uploaded_at,
          updated_at: uploaded_at
        )
      end

      def audit_entry!(bundle:, auditable:, action:, user:, reason:, changes_jsonb:, timestamp:)
        entry = bundle.workspace.audit_entries.find_or_initialize_by(
          auditable: auditable,
          action: action,
          user: user
        )
        entry.reason = reason
        entry.changes_jsonb = changes_jsonb

        persist_record!(entry, created_at: timestamp, updated_at: timestamp)
      end

      def case_record!(bundle:, title:, customer:, job:, appointment:, invoice:, opened_by:, assignee:, case_type:, status:, priority:, outcome:, summary:, opened_at:, closed_at: nil, due_at: nil, evidence_requirements:)
        upsert_record!(
          bundle.workspace.case_records,
          { title: title, customer: customer },
          job: job,
          appointment: appointment,
          invoice: invoice,
          opened_by: opened_by,
          assignee: assignee,
          case_type: case_type,
          status: status,
          priority: priority,
          outcome: outcome,
          summary: summary,
          opened_at: opened_at,
          closed_at: closed_at,
          due_at: due_at,
          evidence_requirements_jsonb: evidence_requirements,
          created_at: opened_at,
          updated_at: closed_at || opened_at
        )
      end

      def case_task!(bundle:, case_record:, title:, assignee:, status:, description:, due_on:, completed_at: nil)
        upsert_record!(
          bundle.workspace.case_tasks,
          { case_record: case_record, title: title },
          assignee: assignee,
          status: status,
          description: description,
          due_on: due_on,
          completed_at: completed_at,
          created_at: case_record.opened_at,
          updated_at: completed_at || case_record.opened_at
        )
      end

      def testimonial_request!(bundle:, token:, customer:, job:, appointment:, delivery_channel:, status:, requested_at:, completed_at:, expires_at:)
        upsert_record!(
          bundle.workspace.testimonial_requests,
          { token: token },
          customer: customer,
          job: job,
          appointment: appointment,
          delivery_channel: delivery_channel,
          status: status,
          requested_at: requested_at,
          completed_at: completed_at,
          expires_at: expires_at,
          created_at: requested_at,
          updated_at: completed_at || requested_at
        )
      end

      def testimonial!(bundle:, testimonial_request:, customer:, media_type:, permission_status:, status:, quote_text:, submitted_at:, tag_list:, video_url: nil)
        upsert_record!(
          bundle.workspace.testimonials,
          { testimonial_request: testimonial_request, customer: customer },
          media_type: media_type,
          permission_status: permission_status,
          status: status,
          quote_text: quote_text,
          submitted_at: submitted_at,
          tag_list: tag_list,
          video_url: video_url,
          created_at: submitted_at,
          updated_at: submitted_at
        )
      end

      def webhook_delivery!(bundle:, provider:, idempotency_key:, integration:, event_type:, external_id:, status:, signature_valid:, processed_at:, payload_jsonb:, failure_reason: nil)
        upsert_record!(
          bundle.workspace.webhook_deliveries,
          { provider: provider, idempotency_key: idempotency_key },
          integration: integration,
          event_type: event_type,
          external_id: external_id,
          status: status,
          signature_valid: signature_valid,
          processed_at: processed_at,
          failure_reason: failure_reason,
          payload_jsonb: payload_jsonb,
          created_at: processed_at,
          updated_at: processed_at
        )
      end
    end
  end
end
