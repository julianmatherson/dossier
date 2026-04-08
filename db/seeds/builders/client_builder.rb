module DossierSeeds
  module Builders
    class ClientBuilder
      include Helpers::RecordHelpers

      def customer!(bundle:, email:, name:, company_name:, status:, created_by:, notes:, phone:, created_at:)
        upsert_record!(
          bundle.workspace.customers,
          { email: email },
          created_by: created_by,
          name: name,
          company_name: company_name,
          phone: phone,
          time_zone: bundle.spec.fetch(:time_zone),
          status: status,
          notes: notes,
          created_at: created_at,
          updated_at: created_at + 2.days
        )
      end
    end
  end
end
