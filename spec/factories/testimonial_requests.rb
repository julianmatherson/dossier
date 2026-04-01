FactoryBot.define do
  factory :testimonial_request do
    association :workspace
    customer { association :customer, workspace: workspace }
    job { association :job, workspace: workspace, customer: customer }
    appointment { association :appointment, workspace: workspace, customer: customer, job: job }
    sequence(:token) { |n| "testimonial-request-#{n}" }
    delivery_channel { "email" }
    status { "sent" }
    requested_at { 2.days.ago }
    expires_at { 5.days.from_now }
  end
end
