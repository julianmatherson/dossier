class Current < ActiveSupport::CurrentAttributes
  attribute :user, :workspace, :membership, :user_session
end
