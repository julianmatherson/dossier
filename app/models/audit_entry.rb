class AuditEntry < ApplicationRecord
  belongs_to :workspace
  belongs_to :user, optional: true
  belongs_to :auditable, polymorphic: true
end
