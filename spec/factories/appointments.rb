FactoryBot.define do
  factory :appointment do
    association :workspace
    customer { association :customer, workspace: workspace }
    job { association :job, workspace: workspace, customer: customer }
    assigned_user { association :user }
    starts_at { 2.days.from_now.change(hour: 11, min: 0) }
    ends_at { starts_at + 1.hour }
    location { "On site" }
    status { "scheduled" }
  end
end
