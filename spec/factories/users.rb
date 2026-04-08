FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    first_name { "Jordan" }
    last_name { "Case" }
    time_zone { "Central Time (US & Canada)" }
    system_role { :member }
    password { "password123!" }
    password_confirmation { "password123!" }

    trait :platform_admin do
      system_role { :platform_admin }
    end
  end
end
