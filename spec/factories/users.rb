FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    first_name { "Jordan" }
    last_name { "Case" }
    time_zone { "Central Time (US & Canada)" }
    system_role { :owner }
    password { "password123!" }
    password_confirmation { "password123!" }
  end
end
