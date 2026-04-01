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
  end
end
