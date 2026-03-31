class CreateGrowthAndIntegrationTables < ActiveRecord::Migration[8.1]
  def change
    create_table :testimonial_requests do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.references :job, foreign_key: true
      t.references :appointment, foreign_key: true
      t.string :token, null: false
      t.string :delivery_channel, null: false, default: "email"
      t.string :status, null: false, default: "pending"
      t.datetime :requested_at
      t.datetime :completed_at
      t.datetime :expires_at

      t.timestamps
    end
    add_index :testimonial_requests, :token, unique: true

    create_table :testimonials do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :testimonial_request, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.string :media_type, null: false, default: "text"
      t.text :quote_text
      t.string :video_url
      t.string :permission_status, null: false, default: "pending"
      t.string :status, null: false, default: "submitted"
      t.string :tag_list
      t.datetime :submitted_at

      t.timestamps
    end

    create_table :recovery_sequences do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :subject, polymorphic: true
      t.string :sequence_type, null: false
      t.string :status, null: false, default: "draft"
      t.datetime :started_at
      t.datetime :stopped_at
      t.datetime :last_step_at
      t.jsonb :metadata_jsonb, null: false, default: {}

      t.timestamps
    end

    create_table :integrations do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :provider, null: false
      t.string :status, null: false, default: "disconnected"
      t.jsonb :settings_jsonb, null: false, default: {}
      t.datetime :connected_at
      t.datetime :last_synced_at

      t.timestamps
    end
    add_index :integrations, [ :workspace_id, :provider ], unique: true

    create_table :webhook_deliveries do |t|
      t.references :workspace, foreign_key: true
      t.references :integration, foreign_key: true
      t.string :provider, null: false
      t.string :event_type
      t.string :external_id
      t.string :idempotency_key
      t.boolean :signature_valid, null: false, default: false
      t.datetime :processed_at
      t.string :status, null: false, default: "received"
      t.text :failure_reason
      t.jsonb :payload_jsonb, null: false, default: {}

      t.timestamps
    end
    add_index :webhook_deliveries, [ :provider, :idempotency_key ], unique: true
  end
end
