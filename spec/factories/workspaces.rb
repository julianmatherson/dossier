FactoryBot.define do
  factory :workspace do
    association :account
    sequence(:name) { |n| "Workspace #{n}" }
    sequence(:slug) { |n| "workspace-#{n}" }
    vertical { "photographer" }
    time_zone { "Central Time (US & Canada)" }
    status { "active" }
  end
end
