FactoryBot.define do
  factory :action_link do
    association :workspace
    subject { association :job, workspace: workspace }
    sequence(:token) { |n| "token-#{n}" }
    action_type { "deposit" }
    status { "pending" }
    single_use { true }
    expires_at { 2.days.from_now }
  end
end
