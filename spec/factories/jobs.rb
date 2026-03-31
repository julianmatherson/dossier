FactoryBot.define do
  factory :job do
    association :workspace
    customer { association :customer, workspace: workspace }
    association :owner, factory: :user
    sequence(:title) { |n| "Job #{n}" }
    sequence(:reference_number) { |n| "JOB-#{n}" }
    status { "draft" }
    currency { "USD" }
    subtotal_cents { 50_000 }
    deposit_amount_cents { 10_000 }
  end
end
