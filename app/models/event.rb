class Event < ApplicationRecord
  belongs_to :workspace
  belongs_to :actor, polymorphic: true, optional: true
  belongs_to :subject, polymorphic: true, optional: true

  validates :event_type, :occurred_at, presence: true
  validate :event_type_must_be_registered

  scope :recent_first, -> { order(occurred_at: :desc) }

  private

  def event_type_must_be_registered
    return if EventTaxonomy.valid?(event_type)

    errors.add(:event_type, "must be defined in the taxonomy")
  end
end
