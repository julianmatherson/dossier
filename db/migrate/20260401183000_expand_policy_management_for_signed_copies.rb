class ExpandPolicyManagementForSignedCopies < ActiveRecord::Migration[8.1]
  def change
    add_column :policy_templates, :content_mode, :string, null: false, default: "form"

    add_column :policy_acknowledgments, :signer_name, :string
    add_column :policy_acknowledgments, :signer_email, :string
    add_column :policy_acknowledgments, :policy_snapshot_jsonb, :jsonb, null: false, default: {}

    add_index :policy_templates, [ :workspace_id, :content_mode ]
  end
end
