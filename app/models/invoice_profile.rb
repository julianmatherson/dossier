class InvoiceProfile < ApplicationRecord
  MAX_CUSTOM_FIELDS = 8

  belongs_to :workspace

  has_one_attached :company_logo

  validates :workspace_id, uniqueness: true
  validate :field_definitions_are_valid

  before_validation :normalize_field_definitions

  def custom_field_labels_text
    field_definitions_jsonb.filter_map { |field| field["label"] }.join("\n")
  end

  def custom_field_labels_text=(value)
    self.field_definitions_jsonb = value.to_s.lines.map { |line| { "label" => line.to_s.strip } }
  end

  def company_name_or_default
    company_name.presence || workspace.name
  end

  def build_custom_fields_snapshot
    field_definitions_jsonb.map do |field|
      {
        "label" => field["label"],
        "value" => ""
      }
    end
  end

  private

  def normalize_field_definitions
    self.field_definitions_jsonb = Array(field_definitions_jsonb).filter_map do |field|
      normalized_field = field.respond_to?(:to_h) ? field.to_h : field
      label = normalized_field.is_a?(Hash) ? normalized_field["label"].presence || normalized_field[:label].presence : normalized_field.to_s.presence
      next if label.blank?

      { "label" => label.to_s.strip }
    end.uniq { |field| field["label"].downcase }
  end

  def field_definitions_are_valid
    return if field_definitions_jsonb.size <= MAX_CUSTOM_FIELDS

    errors.add(:field_definitions_jsonb, "supports up to #{MAX_CUSTOM_FIELDS} custom invoice fields")
  end
end
