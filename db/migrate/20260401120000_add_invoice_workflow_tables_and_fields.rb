class AddInvoiceWorkflowTablesAndFields < ActiveRecord::Migration[8.1]
  def change
    create_table :invoice_profiles do |t|
      t.references :workspace, null: false, foreign_key: true, index: { unique: true }
      t.string :company_name
      t.string :company_email
      t.string :company_phone
      t.text :company_address
      t.text :default_message
      t.text :default_terms
      t.jsonb :field_definitions_jsonb, null: false, default: []

      t.timestamps
    end

    change_table :invoices, bulk: true do |t|
      t.string :summary
      t.text :notes
      t.jsonb :custom_fields_jsonb, null: false, default: []
      t.jsonb :policy_snapshot_jsonb, null: false, default: []
    end
  end
end
