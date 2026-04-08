module DossierSeeds
  module Helpers
    class ConsoleReporter
      def initialize(summary:, io:, password:)
        @summary = summary
        @io = io
        @password = password
      end

      def print!
        io.puts
        io.puts "Dossier demo seed complete"
        io.puts "Password for seeded demo users: #{password}"
        io.puts
        io.puts "Organizations"
        summary.fetch(:organizations).each do |organization|
          io.puts "- #{organization.fetch(:name)} (#{organization.fetch(:profile)})"
        end
        io.puts
        io.puts "Demo Accounts"
        summary.fetch(:demo_accounts).group_by { |account| account.fetch(:group) }.each do |group, accounts|
          io.puts "- #{group}"
          accounts.each do |account|
            io.puts "  #{account.fetch(:email)} | #{account.fetch(:label)}"
          end
        end
        io.puts
        io.puts "QA Scenarios"
        summary.fetch(:notable_scenarios).each do |scenario|
          io.puts "- #{scenario}"
        end
        io.puts
        io.puts "Unsupported Or Mapped"
        summary.fetch(:unsupported).each do |item|
          io.puts "- #{item}"
        end
        io.puts
        io.puts "Seed Totals"
        io.puts "- Workspaces: #{summary.fetch(:workspace_count)}"
        io.puts "- Users: #{summary.fetch(:user_count)}"
        io.puts "- Clients: #{summary.fetch(:customer_count)}"
        io.puts "- Appointments: #{summary.fetch(:appointment_count)}"
        io.puts "- Invoices: #{summary.fetch(:invoice_count)}"
        io.puts "- Policy acknowledgments: #{summary.fetch(:policy_acknowledgment_count)}"
        io.puts "- Testimonials: #{summary.fetch(:testimonial_count)}"
        io.puts "- Cases: #{summary.fetch(:case_count)}"
        io.puts "- Timeline events: #{summary.fetch(:event_count)}"
        io.puts "- Activity span: #{summary.fetch(:date_span)}"
      end

      private

      attr_reader :summary, :io, :password
    end
  end
end
