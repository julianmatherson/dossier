FactoryBot.define do
  factory :invoice do
    association :workspace
    customer { association :customer, workspace: workspace }
    job { association :job, workspace: workspace, customer: customer }
    sequence(:number) { |n| "INV-#{n}" }
    status { "issued" }
    due_on { 7.days.from_now.to_date }
    total_cents { 25_000 }
    balance_cents { 12_500 }
    issued_at { 1.day.ago }
  end
end
