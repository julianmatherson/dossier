FactoryBot.define do
  factory :membership do
    association :user
    association :account
    workspace { association :workspace, account: account }
    role { association :role, account: account }
    status { "active" }
  end
end
