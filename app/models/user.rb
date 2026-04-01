class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  attr_accessor :business_name, :workspace_name

  enum :system_role, { operator: 0, admin: 1, owner: 2 }, default: :operator

  has_many :memberships, dependent: :destroy
  has_many :accounts, -> { distinct }, through: :memberships
  has_many :workspaces, -> { distinct }, through: :memberships
  has_many :created_customers, class_name: "Customer", foreign_key: :created_by_id, inverse_of: :created_by, dependent: :nullify
  has_many :owned_jobs, class_name: "Job", foreign_key: :owner_id, inverse_of: :owner, dependent: :nullify
  has_many :assigned_appointments, class_name: "Appointment", foreign_key: :assigned_user_id, inverse_of: :assigned_user, dependent: :nullify
  has_many :opened_cases, class_name: "CaseRecord", foreign_key: :opened_by_id, inverse_of: :opened_by, dependent: :nullify
  has_many :assigned_tasks, class_name: "CaseTask", foreign_key: :assignee_id, inverse_of: :assignee, dependent: :nullify
  has_many :audit_entries, dependent: :nullify

  validates :first_name, :last_name, presence: true

  def full_name
    [ first_name, last_name ].compact.join(" ").presence || email
  end
end
