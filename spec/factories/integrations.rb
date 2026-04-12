FactoryBot.define do
  factory :integration do
    association :workspace
    provider { "Stripe" }
    status { "connected" }
    connected_at { Time.current }
  end
end
