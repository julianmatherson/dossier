class AddPrivilegedAccessControls < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.datetime :mfa_enabled_at
      t.string :mfa_delivery_method, null: false, default: "email"
      t.string :mfa_code_digest
      t.datetime :mfa_code_sent_at
      t.datetime :mfa_code_expires_at
      t.integer :privileged_failed_attempts, null: false, default: 0
      t.datetime :privileged_locked_until_at
    end

    create_table :user_sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :session_token_digest, null: false
      t.datetime :signed_in_at, null: false
      t.datetime :last_seen_at, null: false
      t.datetime :signed_out_at
      t.datetime :revoked_at
      t.references :revoked_by, foreign_key: { to_table: :users }
      t.string :ip_address
      t.text :user_agent
      t.datetime :mfa_verified_at

      t.timestamps
    end

    add_index :user_sessions, :session_token_digest, unique: true
    add_index :user_sessions, [ :user_id, :last_seen_at ]
  end
end
