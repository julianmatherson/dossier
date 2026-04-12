FactoryBot.define do
  factory :ai_run do
    association :workspace
    association :actor, factory: :user
    trigger_mode { "manual" }
    run_type { "triage" }
    status { "completed" }
    provider_key { "fake" }
    provider_model { "dossier-fake-v1" }
    prompt_version { "triage-v1" }
    redaction_policy { "redacted" }
    input_fingerprint { SecureRandom.hex(8) }
    output_jsonb { {} }
    usage_jsonb { {} }
    metadata_jsonb { {} }
    started_at { 1.minute.ago }
    completed_at { Time.current }
  end
end
