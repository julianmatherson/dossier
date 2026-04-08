module DossierSeeds
  module Builders
    class PolicyBuilder
      include Helpers::RecordHelpers

      TEMPLATE_DEFINITIONS = [
        [ :deposit, "Reservation Deposit Policy" ],
        [ :cancellation, "Cancellation Window Policy" ],
        [ :refund, "Refund Review Policy" ],
        [ :scope_change, "Scope Change Approval" ],
        [ :completion, "Completion Signoff Policy" ]
      ].freeze

      def initialize
        @sample_pdf_path = Rails.root.join("spec/fixtures/files/sample-policy.pdf")
      end

      def seed_templates!(bundle)
        templates = TEMPLATE_DEFINITIONS.each_with_object({}) do |(category, name), collection|
          template = upsert_record!(
            bundle.workspace.policy_templates,
            { name: name },
            category: category,
            content_mode: "form",
            version: 1,
            active: true,
            body: policy_body(bundle.spec, category),
            created_at: 11.months.ago,
            updated_at: 4.months.ago
          )

          if category == :completion
            attach_sample_pdf!(template)
            if template.source_document.attached? && !template.uploaded_pdf?
              template.update!(content_mode: "uploaded_pdf")
              apply_timestamps!(template, created_at: 11.months.ago, updated_at: 4.months.ago)
            end
          end
          collection[category] = template
        end

        bundle.policy_templates = templates
      end

      def policy_acknowledgment!(bundle:, policy_template:, customer:, appointment:, raw_token:, action_type:, status:, sent_to:, requested_at:, completed_at: nil, viewed_at: nil, expires_at:, actor:, signer_name: nil, signer_email: nil, request_ip: "127.0.0.1", user_agent: "Seeded browser", event_seed_key: nil)
        acknowledgment_status = completed_at.present? ? "acknowledged" : "pending"
        acknowledgment = upsert_record!(
          bundle.workspace.policy_acknowledgments,
          { policy_template: policy_template, customer: customer, appointment: appointment },
          status: acknowledgment_status,
          acknowledged_at: completed_at,
          signer_name: signer_name,
          signer_email: signer_email || sent_to,
          ip_address: completed_at.present? ? request_ip : nil,
          user_agent: completed_at.present? ? user_agent : nil,
          policy_snapshot_jsonb: policy_template.build_policy_snapshot,
          created_at: requested_at,
          updated_at: completed_at || viewed_at || requested_at
        )

        attach_snapshot_pdf!(acknowledgment, policy_template)

        action_link_status = case status
        when "completed" then "completed"
        when "viewed" then "viewed"
        when "revoked" then "revoked"
        when "expired" then "expired"
        else "pending"
        end

        action_link = ensure_action_link!(
          workspace: bundle.workspace,
          raw_token: raw_token,
          attributes: {
            subject: acknowledgment,
            action_type: action_type,
            sent_to: sent_to,
            status: action_link_status,
            expires_at: expires_at,
            completed_at: completed_at,
            last_sent_at: requested_at,
            last_accessed_at: viewed_at || completed_at,
            viewed_at: viewed_at || completed_at,
            viewed_by_ip: (viewed_at || completed_at).present? ? request_ip : nil,
            viewed_user_agent: (viewed_at || completed_at).present? ? user_agent : nil,
            created_at: requested_at,
            updated_at: completed_at || viewed_at || requested_at
          }
        )

        acknowledgment.update!(action_link: action_link) if acknowledgment.action_link != action_link

        if viewed_at.present? || completed_at.present?
          ensure_action_link_access_log!(
            action_link: action_link,
            request_kind: "view",
            outcome: completed_at.present? ? "allowed" : viewed_outcome_for(status),
            ip_address: request_ip,
            user_agent: user_agent,
            accessed_at: viewed_at || completed_at
          )
        end

        if completed_at.present?
          ensure_action_link_access_log!(
            action_link: action_link,
            request_kind: "complete",
            outcome: "completed",
            ip_address: request_ip,
            user_agent: user_agent,
            accessed_at: completed_at
          )
          ensure_event!(
            workspace: bundle.workspace,
            seed_key: event_seed_key || "#{bundle.spec.fetch(:key)}-#{customer.id}-#{policy_template.category}-terms",
            subject: acknowledgment,
            actor: actor,
            event_type: "terms_acknowledged",
            channel: "action_link",
            occurred_at: completed_at,
            payload: {
              policy_name: policy_template.name,
              customer_id: customer.id,
              appointment_id: appointment&.id
            }
          )
        end

        action_link
      end

      private

      def attach_sample_pdf!(template)
        return if template.source_document.attached?
        return unless File.exist?(@sample_pdf_path)

        template.source_document.attach(
          io: File.open(@sample_pdf_path),
          filename: "sample-policy.pdf",
          content_type: "application/pdf"
        )
      end

      def attach_snapshot_pdf!(acknowledgment, policy_template)
        return if acknowledgment.source_document.attached?
        return unless policy_template.source_document.attached?

        acknowledgment.source_document.attach(policy_template.source_document.blob)
      end

      def viewed_outcome_for(status)
        case status
        when "revoked" then "revoked"
        when "expired" then "expired"
        else "allowed"
        end
      end

      def policy_body(org_spec, category)
        case category
        when :deposit
          "A signed deposit reserves the #{org_spec.fetch(:business_type)} schedule and documents the booking terms for the related job."
        when :cancellation
          "Changes inside the posted cancellation window require documented approval or the retained fee stays attached to the customer timeline."
        when :refund
          "Refund reviews must reference the signed policy history, service notes, and payment timeline before any credit is issued."
        when :scope_change
          "Any change to the approved scope must be accepted in writing before work, billing, or scheduling changes are committed."
        else
          "Completion approval confirms the customer received the promised work and that the evidence record is ready for follow-up or dispute review."
        end
      end
    end
  end
end
