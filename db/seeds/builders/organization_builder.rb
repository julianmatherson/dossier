module DossierSeeds
  module Builders
    class OrganizationBuilder
      include Helpers::RecordHelpers

      WorkspaceBundle = Struct.new(
        :spec,
        :account,
        :workspace,
        :roles,
        :users,
        :invoice_profile,
        :policy_templates,
        keyword_init: true
      )

      def initialize(summary:)
        @summary = summary
      end

      def call(org_spec:)
        account = upsert_record!(
          Account,
          { slug: org_spec.fetch(:account_slug) },
          name: org_spec.fetch(:name),
          status: org_spec.fetch(:account_status),
          onboarding_notes: "#{org_spec.fetch(:business_type).humanize} demo account seeded for local QA and screenshots."
        )

        workspace = upsert_record!(
          account.workspaces,
          { slug: org_spec.fetch(:workspace_slug) },
          name: org_spec.fetch(:workspace_name),
          status: org_spec.fetch(:workspace_status),
          vertical: org_spec.fetch(:vertical),
          time_zone: org_spec.fetch(:time_zone),
          settings: {
            "playbook" => "timeline-first",
            "seed_key" => org_spec.fetch(:key).to_s,
            "seed_profile" => org_spec.fetch(:profile).to_s
          }
        )

        roles = Data::Catalog::ROLE_TEMPLATES.each_with_object({}) do |(role_name, role_attributes), collection|
          collection[role_name] = upsert_record!(
            account.roles,
            { key: role_attributes.fetch(:key) },
            role_attributes.except(:key)
          )
        end

        invoice_profile = upsert_record!(
          InvoiceProfile,
          { workspace: workspace },
          company_name: org_spec.fetch(:name),
          company_email: "billing@#{org_spec.fetch(:email_domain)}",
          company_phone: Data::Catalog.phone(org_spec.fetch(:phone_area_code), 0),
          company_address: org_spec.fetch(:address),
          default_message: org_spec.fetch(:default_message),
          default_terms: org_spec.fetch(:default_terms),
          field_definitions_jsonb: org_spec.fetch(:invoice_fields).map { |label| { "label" => label } }
        )

        seed_integrations!(workspace:, org_spec:)

        summary.fetch(:organizations) << {
          name: org_spec.fetch(:name),
          profile: org_spec.fetch(:profile).to_s.humanize
        }

        WorkspaceBundle.new(
          spec: org_spec,
          account: account,
          workspace: workspace,
          roles: roles,
          users: Hash.new { |hash, key| hash[key] = [] },
          invoice_profile: invoice_profile,
          policy_templates: {}
        )
      end

      private

      attr_reader :summary

      def seed_integrations!(workspace:, org_spec:)
        providers = {
          "stripe" => {
            status: "connected",
            connected_at: 9.months.ago,
            last_synced_at: 6.hours.ago,
            settings_jsonb: { account_label: "#{org_spec.fetch(:name)} Stripe" }
          },
          "gmail" => {
            status: "connected",
            connected_at: 6.months.ago,
            last_synced_at: 3.hours.ago,
            settings_jsonb: { mailbox: "ops@#{org_spec.fetch(:email_domain)}" }
          },
          "twilio" => {
            status: "connected",
            connected_at: 5.months.ago,
            last_synced_at: 2.hours.ago,
            settings_jsonb: { line: "+1#{org_spec.fetch(:phone_area_code)}5550199" }
          },
          "calendly" => {
            status: "error",
            connected_at: 4.months.ago,
            last_synced_at: 1.day.ago,
            settings_jsonb: { last_error: "signature_mismatch" }
          }
        }

        providers.each do |provider, attributes|
          upsert_record!(
            workspace.integrations,
            { provider: provider },
            attributes
          )
        end
      end
    end
  end
end
