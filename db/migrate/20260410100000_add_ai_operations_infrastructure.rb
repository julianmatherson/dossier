class AddAiOperationsInfrastructure < ActiveRecord::Migration[8.1]
  def change
    create_table :ai_runs do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :actor, foreign_key: { to_table: :users }
      t.references :source, polymorphic: true
      t.string :trigger_mode, null: false, default: "manual"
      t.string :run_type, null: false, default: "triage"
      t.string :status, null: false, default: "pending"
      t.string :provider_key, null: false, default: "fake"
      t.string :model_name
      t.string :prompt_version
      t.string :redaction_policy, null: false, default: "redacted"
      t.string :input_fingerprint
      t.jsonb :output_jsonb, null: false, default: {}
      t.jsonb :usage_jsonb, null: false, default: {}
      t.jsonb :metadata_jsonb, null: false, default: {}
      t.text :error_message
      t.datetime :started_at
      t.datetime :completed_at

      t.timestamps
    end

    add_index :ai_runs, [ :workspace_id, :status, :created_at ]
    add_index :ai_runs, [ :workspace_id, :run_type, :created_at ]

    create_table :ai_suggestions do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :ai_run, null: false, foreign_key: true
      t.references :subject, polymorphic: true
      t.string :suggestion_type, null: false
      t.string :status, null: false, default: "pending"
      t.decimal :confidence, precision: 4, scale: 3, null: false, default: "0.0"
      t.string :title, null: false
      t.text :summary
      t.jsonb :proposed_payload_jsonb, null: false, default: {}
      t.references :applied_record, polymorphic: true
      t.references :reviewer, foreign_key: { to_table: :users }
      t.datetime :reviewed_at
      t.string :dedupe_key, null: false

      t.timestamps
    end

    add_index :ai_suggestions, [ :workspace_id, :status, :created_at ]
    add_index :ai_suggestions, [ :workspace_id, :dedupe_key, :status ], unique: true, name: "index_ai_suggestions_on_workspace_dedupe_status"

    change_column_null :tasks, :case_id, true
    add_reference :tasks, :subject, polymorphic: true
    add_reference :tasks, :created_by, foreign_key: { to_table: :users }
    add_reference :tasks, :ai_suggestion, foreign_key: true
    add_column :tasks, :priority, :string, null: false, default: "normal"
    add_column :tasks, :source, :string, null: false, default: "manual"
    add_column :tasks, :metadata_jsonb, :jsonb, null: false, default: {}

    add_index :tasks, [ :workspace_id, :status, :due_on ]
  end
end
