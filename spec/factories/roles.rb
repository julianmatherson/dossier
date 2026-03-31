FactoryBot.define do
  factory :role do
    association :account
    sequence(:key) { |n| "role-#{n}" }
    sequence(:name) { |n| "Role #{n}" }
    system { false }
    permissions_jsonb { {} }
  end
end
