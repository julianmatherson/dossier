FactoryBot.define do
  factory :policy_template do
    association :workspace
    sequence(:name) { |n| "Policy #{n}" }
    category { "deposit" }
    content_mode { "form" }
    version { 1 }
    active { true }
    body { "A signed deposit reserves the appointment." }
  end
end
