FactoryBot.define do
  factory :task do
    association :workspace
    association :assignee, factory: :user
    association :created_by, factory: :user
    sequence(:title) { |n| "Task #{n}" }
    description { "Follow-up detail." }
    status { "open" }
    priority { "normal" }
    source { "manual" }

    trait :ai_auto do
      source { "ai_auto" }
    end

    trait :completed do
      status { "completed" }
      completed_at { Time.current }
    end
  end
end
