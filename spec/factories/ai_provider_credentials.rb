FactoryBot.define do
  factory :ai_provider_credential do
    association :workspace

    transient do
      api_key_value { nil }
    end

    after(:build) do |credential, evaluator|
      credential.api_key = evaluator.api_key_value if evaluator.api_key_value.present?
    end
  end
end
