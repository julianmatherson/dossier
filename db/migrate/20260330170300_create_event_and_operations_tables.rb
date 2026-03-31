class CreateEventAndOperationsTables < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :actor, polymorphic: true
      t.references :subject, polymorphic: true
      t.string :event_type, null: false
      t.string :channel, null: false, default: "system"
      t.datetime :occurred_at, null: false
      t.integer :payload_version, null: false, default: 1
      t.jsonb :payload_jsonb, null: false, default: {}
      t.jsonb :metadata_jsonb, null: false, default: {}
      t.string :immutable_hash, null: false

      t.timestamps
    end
    add_index :events, [ :workspace_id, :occurred_at ]
    add_index :events, [ :workspace_id, :event_type ]

    create_table :audit_entries do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :user, foreign_key: true
      t.references :auditable, polymorphic: true, null: false
      t.string :action, null: false
      t.string :reason
      t.jsonb :changes_jsonb, null: false, default: {}

      t.timestamps
    end

    create_table :attachments do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :attachable, polymorphic: true
      t.string :title
      t.string :attachment_kind
      t.string :file_key
      t.string :content_type
      t.bigint :byte_size, null: false, default: 0
      t.datetime :uploaded_at

      t.timestamps
    end

    create_table :messages do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :customer, foreign_key: true
      t.references :job, foreign_key: true
      t.references :action_link, foreign_key: true
      t.string :direction, null: false, default: "outbound"
      t.string :channel, null: false, default: "email"
      t.string :status, null: false, default: "draft"
      t.text :body
      t.datetime :sent_at
      t.datetime :delivered_at
      t.string :external_id

      t.timestamps
    end

    create_table :cases do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :customer, foreign_key: true
      t.references :job, foreign_key: true
      t.references :opened_by, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.text :summary
      t.string :status, null: false, default: "open"
      t.string :priority, null: false, default: "normal"
      t.datetime :opened_at
      t.datetime :closed_at

      t.timestamps
    end

    create_table :tasks do |t|
      t.references :workspace, null: false, foreign_key: true
      t.bigint :case_id, null: false
      t.references :assignee, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.text :description
      t.string :status, null: false, default: "open"
      t.date :due_on
      t.datetime :completed_at

      t.timestamps
    end
    add_foreign_key :tasks, :cases, column: :case_id
    add_index :tasks, :case_id
  end
end
