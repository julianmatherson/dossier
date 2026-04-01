FactoryBot.define do
  factory :recovery_sequence do
    association :workspace
    subject { association :invoice, workspace: workspace }
    sequence_type { "invoice_overdue" }
    status { "active" }
    started_at { 2.days.ago }
    last_step_at { 1.day.ago }
    metadata_jsonb { { "step" => "email_1" } }
  end
end
