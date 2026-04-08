require_relative "helpers/record_helpers"
require_relative "helpers/time_helpers"
require_relative "helpers/console_reporter"
require_relative "data/catalog"
require_relative "builders/organization_builder"
require_relative "builders/user_builder"
require_relative "builders/client_builder"
require_relative "builders/appointment_builder"
require_relative "builders/invoice_builder"
require_relative "builders/policy_builder"
require_relative "builders/timeline_builder"
require_relative "builders/scenario_builder"

module DossierSeeds
  class Bootstrap
    include Helpers::RecordHelpers

    def initialize(profile: ENV.fetch("SEED_PROFILE", "full"), reset: ENV["SEED_RESET"] == "true", io: $stdout)
      @profile = profile.to_sym
      @reset = reset
      @io = io
      @summary = {
        organizations: [],
        demo_accounts: [],
        notable_scenarios: [],
        unsupported: Data::Catalog.unsupported_scenarios.dup
      }
    end

    def call
      srand(Data::Catalog::SEED_RANDOM)
      Random.srand(Data::Catalog::SEED_RANDOM)
      Time.zone = Data::Catalog::DEFAULT_TIME_ZONE

      reset_demo_data! if reset

      bundles = ActiveRecord::Base.transaction do
        organization_builder = Builders::OrganizationBuilder.new(summary: summary)
        user_builder = Builders::UserBuilder.new(summary: summary, password: Data::Catalog.password)
        scenario_builder = Builders::ScenarioBuilder.new(summary: summary)

        workspace_bundles = Data::Catalog.organizations_for(profile).map do |org_spec|
          bundle = organization_builder.call(org_spec:)
          user_builder.seed_workspace_users!(bundle)
          scenario_builder.seed_workspace!(bundle)
          bundle
        end

        user_builder.seed_global_users!(workspace_bundles)
        workspace_bundles
      end

      summarize!(bundles)
      Helpers::ConsoleReporter.new(summary: summary, io: io, password: Data::Catalog.password).print!
      summary
    end

    private

    attr_reader :profile, :reset, :io, :summary

    def reset_demo_data!
      Data::Catalog.organizations_for(profile).each do |org|
        Account.find_by(slug: org.fetch(:account_slug))&.destroy!
      end

      patterns = Data::Catalog.demo_account_emails_for(profile)
      query = patterns.map { "email LIKE ?" }.join(" OR ")
      User.where(query, *patterns).find_each(&:destroy!)
    end

    def summarize!(bundles)
      workspaces = bundles.map(&:workspace)
      summary[:workspace_count] = workspaces.count
      summary[:user_count] = User.joins(:memberships).where(memberships: { workspace_id: workspaces.map(&:id) }).distinct.count
      summary[:customer_count] = Customer.where(workspace: workspaces).count
      summary[:appointment_count] = Appointment.where(workspace: workspaces).count
      summary[:invoice_count] = Invoice.where(workspace: workspaces).count
      summary[:policy_acknowledgment_count] = PolicyAcknowledgment.where(workspace: workspaces).count
      summary[:testimonial_count] = Testimonial.where(workspace: workspaces).count
      summary[:case_count] = CaseRecord.where(workspace: workspaces).count
      summary[:event_count] = Event.where(workspace: workspaces).count
      summary[:date_span] = format_date_span(workspaces)
      summary[:organizations].uniq!
      summary[:demo_accounts].uniq! { |account| account.fetch(:email) }
      summary[:notable_scenarios].uniq!
    end

    def format_date_span(workspaces)
      earliest = [
        Customer.where(workspace: workspaces).minimum(:created_at),
        Appointment.where(workspace: workspaces).minimum(:starts_at),
        Invoice.where(workspace: workspaces).minimum(:issued_at),
        Event.where(workspace: workspaces).minimum(:occurred_at)
      ].compact.min
      latest = [
        Appointment.where(workspace: workspaces).maximum(:starts_at),
        Invoice.where(workspace: workspaces).maximum(:due_on)&.to_time,
        Event.where(workspace: workspaces).maximum(:occurred_at)
      ].compact.max

      "#{earliest.to_date.iso8601} to #{latest.to_date.iso8601}"
    end
  end
end
