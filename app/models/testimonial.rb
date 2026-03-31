class Testimonial < ApplicationRecord
  enum :media_type, { text: "text", video: "video" }, default: :text, validate: true
  enum :permission_status, { pending: "pending", approved: "approved", restricted: "restricted" }, default: :pending, prefix: :permission, validate: true
  enum :status, { submitted: "submitted", approved: "approved", archived: "archived" }, default: :submitted, validate: true

  belongs_to :workspace
  belongs_to :testimonial_request, optional: true
  belongs_to :customer
end
