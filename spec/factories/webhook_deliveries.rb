FactoryBot.define do
  factory :webhook_delivery do
    association :workspace
    integration { association :integration, workspace: workspace }
    provider { integration.provider }
    event_type { "invoice.payment_failed" }
    sequence(:external_id) { |n| "evt_#{n}" }
    sequence(:idempotency_key) { |n| "key-#{n}" }
    signature_valid { true }
    status { "failed" }
    failure_reason { "Webhook processing failed." }
    payload_jsonb { { "invoice_id" => "inv_demo" } }
  end
end
