class PolicyTemplate < ApplicationRecord
  enum :category, {
    deposit: "deposit",
    cancellation: "cancellation",
    refund: "refund",
    scope_change: "scope_change",
    completion: "completion"
  }, default: :deposit, validate: true
  enum :content_mode, {
    form: "form",
    uploaded_pdf: "uploaded_pdf"
  }, default: :form, validate: true

  belongs_to :workspace
  has_many :policy_acknowledgments, dependent: :restrict_with_exception
  has_one_attached :source_document

  validates :name, :body, presence: true
  validate :source_document_is_pdf
  validate :uploaded_pdf_requires_document

  def build_policy_snapshot
    {
      "policy_template_id" => id,
      "name" => name,
      "category" => category,
      "version" => version,
      "body" => body,
      "content_mode" => content_mode,
      "document_attached" => source_document.attached?,
      "document_filename" => source_document.attached? ? source_document.filename.to_s : nil
    }.compact
  end

  private

  def source_document_is_pdf
    return unless source_document.attached?
    return if source_document.content_type == "application/pdf"
    return if source_document.filename.extension.to_s.casecmp("pdf").zero?

    errors.add(:source_document, "must be a PDF")
  end

  def uploaded_pdf_requires_document
    return unless uploaded_pdf?
    return if source_document.attached?

    errors.add(:source_document, "must be attached when the policy uses an uploaded PDF")
  end
end
