FactoryBot.define do
  factory :role do
    association :account
    sequence(:key) { |n| "role-#{n}" }
    sequence(:name) { |n| "Role #{n}" }
    system { false }
    permissions_jsonb { { all: true } }

    trait :operator_permissions do
      permissions_jsonb { { customers: true, jobs: true, appointments: true } }
    end

    trait :ai_assist_permissions do
      permissions_jsonb do
        {
          customers: true,
          jobs: true,
          appointments: true,
          invoices: true,
          cases: true,
          recovery: true,
          policies: true,
          integrations: true,
          ai_assist: true
        }
      end
    end
  end
end
