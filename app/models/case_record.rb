class CaseRecord < ApplicationRecord
  self.table_name = "cases"

  enum :status, { open: "open", in_review: "in_review", resolved: "resolved", closed: "closed" }, default: :open, validate: true
  enum :priority, { low: "low", normal: "normal", high: "high", urgent: "urgent" }, default: :normal, validate: true

  belongs_to :workspace
  belongs_to :customer, optional: true
  belongs_to :job, optional: true
  belongs_to :opened_by, class_name: "User", optional: true

  has_many :case_tasks, class_name: "CaseTask", foreign_key: :case_id, dependent: :destroy, inverse_of: :case_record

  validates :title, presence: true
end
