FactoryBot.define do
  factory :case_record do
    association :workspace
    customer { association :customer, workspace: workspace }
    job { association :job, workspace: workspace, customer: customer }
    association :opened_by, factory: :user
    association :assignee, factory: :user
    sequence(:title) { |n| "Case #{n}" }
    summary { "Operational follow-up needed." }
    status { "open" }
    priority { "normal" }
    case_type { "general" }
    outcome { "pending" }
    opened_at { Time.current }
  end
end
