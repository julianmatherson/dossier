FactoryBot.define do
  factory :policy_template do
    association :workspace
    sequence(:name) { |n| "Policy #{n}" }
    category { "deposit" }
    version { 1 }
    active { true }
    body { "A signed deposit reserves the appointment." }
  end
end
