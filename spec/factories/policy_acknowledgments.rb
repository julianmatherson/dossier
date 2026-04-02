FactoryBot.define do
  factory :policy_acknowledgment do
    association :workspace
    policy_template { association :policy_template, workspace: workspace }
    customer { association :customer, workspace: workspace }
    appointment { association :appointment, workspace: workspace, customer: customer }
    status { "acknowledged" }
    acknowledged_at { 1.day.ago }
    signer_name { "Taylor Customer" }
    signer_email { customer.email }
    ip_address { "127.0.0.1" }
    user_agent { "RSpec" }
    policy_snapshot_jsonb { policy_template.build_policy_snapshot }
  end
end
