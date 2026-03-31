class CreateCustomersJobsAndAppointments < ActiveRecord::Migration[8.1]
  def change
    create_table :customers do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :created_by, foreign_key: { to_table: :users }
      t.string :name, null: false
      t.string :company_name
      t.string :email
      t.string :phone
      t.string :status, null: false, default: "active"
      t.string :time_zone
      t.text :notes

      t.timestamps
    end
    add_index :customers, [ :workspace_id, :status ]

    create_table :jobs do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.references :owner, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.string :reference_number
      t.string :status, null: false, default: "draft"
      t.text :scope_summary
      t.date :starts_on
      t.date :ends_on
      t.string :currency, null: false, default: "USD"
      t.bigint :subtotal_cents, null: false, default: 0
      t.bigint :deposit_amount_cents, null: false, default: 0

      t.timestamps
    end
    add_index :jobs, [ :workspace_id, :reference_number ], unique: true

    create_table :appointments do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.references :job, null: false, foreign_key: true
      t.references :assigned_user, foreign_key: { to_table: :users }
      t.datetime :starts_at, null: false
      t.datetime :ends_at
      t.string :location
      t.string :status, null: false, default: "scheduled"
      t.datetime :confirmation_sent_at
      t.datetime :confirmed_at
      t.datetime :no_show_logged_at
      t.text :notes

      t.timestamps
    end
    add_index :appointments, [ :workspace_id, :starts_at ]
  end
end
