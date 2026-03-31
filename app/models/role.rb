class Role < ApplicationRecord
  belongs_to :account
  has_many :memberships, dependent: :restrict_with_exception

  validates :key, :name, presence: true
end
