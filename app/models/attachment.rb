class Attachment < ApplicationRecord
  belongs_to :workspace
  belongs_to :attachable, polymorphic: true, optional: true
end
