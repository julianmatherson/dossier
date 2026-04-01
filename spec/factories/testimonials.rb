FactoryBot.define do
  factory :testimonial do
    association :workspace
    customer { association :customer, workspace: workspace }
    testimonial_request { association :testimonial_request, workspace: workspace, customer: customer }
    media_type { "text" }
    quote_text { "Reliable team and clear communication." }
    permission_status { "approved" }
    status { "submitted" }
    tag_list { "homepage" }
    submitted_at { 1.day.ago }
  end
end
