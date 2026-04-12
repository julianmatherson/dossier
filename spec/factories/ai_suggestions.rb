FactoryBot.define do
  factory :ai_suggestion do
    association :workspace
    ai_run { association :ai_run, workspace: workspace }
    suggestion_type { "task" }
    status { "pending" }
    confidence { 0.9 }
    sequence(:title) { |n| "Suggestion #{n}" }
    summary { "Review the suggested follow-up." }
    proposed_payload_jsonb { { "title" => title, "description" => summary } }
    sequence(:dedupe_key) { |n| "suggestion-#{n}" }
  end
end
