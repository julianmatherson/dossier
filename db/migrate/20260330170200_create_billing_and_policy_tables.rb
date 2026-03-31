class CreateBillingAndPolicyTables < ActiveRecord::Migration[8.1]
  def change
    create_table :invoices do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.references :job, foreign_key: true
      t.string :number, null: false
      t.string :status, null: false, default: "draft"
      t.date :due_on
      t.bigint :total_cents, null: false, default: 0
      t.bigint :balance_cents, null: false, default: 0
      t.datetime :issued_at
      t.datetime :paid_at

      t.timestamps
    end
    add_index :invoices, [ :workspace_id, :number ], unique: true

    create_table :payments do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :invoice, foreign_key: true
      t.string :provider
      t.string :provider_payment_id
      t.bigint :amount_cents, null: false, default: 0
      t.string :status, null: false, default: "pending"
      t.datetime :paid_at
      t.text :failure_reason

      t.timestamps
    end
    add_index :payments, [ :workspace_id, :provider_payment_id ]

    create_table :payment_attempts do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :payment, foreign_key: true
      t.references :invoice, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.datetime :attempted_at
      t.string :failure_code
      t.text :failure_message
      t.string :provider_reference

      t.timestamps
    end

    create_table :policy_templates do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :name, null: false
      t.string :category, null: false, default: "deposit"
      t.integer :version, null: false, default: 1
      t.boolean :active, null: false, default: true
      t.text :body, null: false

      t.timestamps
    end

    create_table :action_links do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :token, null: false
      t.string :action_type, null: false
      t.references :subject, polymorphic: true
      t.datetime :expires_at
      t.boolean :single_use, null: false, default: true
      t.string :status, null: false, default: "pending"
      t.string :sent_to
      t.datetime :last_accessed_at
      t.datetime :completed_at

      t.timestamps
    end
    add_index :action_links, :token, unique: true

    create_table :policy_acknowledgments do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :policy_template, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.references :appointment, foreign_key: true
      t.references :action_link, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.datetime :acknowledged_at
      t.string :ip_address
      t.string :user_agent

      t.timestamps
    end
  end
end
