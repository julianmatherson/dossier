FactoryBot.define do
  factory :customer do
    association :workspace
    association :created_by, factory: :user
    sequence(:name) { |n| "Customer #{n}" }
    sequence(:email) { |n| "customer#{n}@example.com" }
    phone { "312-555-0101" }
    status { "active" }
  end
end
