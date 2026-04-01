FactoryBot.define do
  factory :case_task do
    association :workspace
    case_record { association :case_record, workspace: workspace }
    association :assignee, factory: :user
    sequence(:title) { |n| "Task #{n}" }
    description { "Follow-up detail." }
    status { "open" }
  end
end
