class HardenActionLinks < ActiveRecord::Migration[8.1]
  class MigrationActionLink < ApplicationRecord
    self.table_name = "action_links"
  end

  def up
    rename_column :action_links, :token, :delivery_token
    add_column :action_links, :lookup_token_digest, :string
    add_column :action_links, :viewed_at, :datetime
    add_column :action_links, :viewed_by_ip, :string
    add_column :action_links, :viewed_user_agent, :text
    add_column :action_links, :revoked_at, :datetime
    add_reference :action_links, :revoked_by, foreign_key: { to_table: :users }
    add_column :action_links, :last_sent_at, :datetime
    add_column :action_links, :access_count, :integer, default: 0, null: false

    add_index :action_links, :lookup_token_digest, unique: true
    add_index :action_links, :status

    MigrationActionLink.reset_column_information
    MigrationActionLink.find_each do |action_link|
      token = action_link.delivery_token
      next if token.blank?

      attributes = {
        lookup_token_digest: lookup_digest_for(token),
        last_sent_at: action_link.created_at
      }

      if action_link.status == "cancelled"
        attributes[:status] = "revoked"
        attributes[:revoked_at] = action_link.updated_at
      end

      action_link.update_columns(attributes)
    end

    change_column_null :action_links, :delivery_token, false
    change_column_null :action_links, :lookup_token_digest, false
    remove_index :action_links, :delivery_token

    create_table :action_link_access_logs do |t|
      t.references :action_link, null: false, foreign_key: true
      t.string :request_kind, null: false
      t.string :outcome, null: false
      t.string :ip_address
      t.text :user_agent
      t.datetime :accessed_at, null: false

      t.timestamps
    end

    add_index :action_link_access_logs, [ :action_link_id, :ip_address, :accessed_at ], name: "index_action_link_access_logs_on_link_ip_and_accessed_at"
  end

  def down
    drop_table :action_link_access_logs

    add_index :action_links, :delivery_token, unique: true

    MigrationActionLink.reset_column_information
    MigrationActionLink.find_each do |action_link|
      updates = {}

      if action_link.status == "revoked"
        updates[:status] = "cancelled"
      end

      action_link.update_columns(updates) if updates.present?
    end

    remove_index :action_links, :status
    remove_index :action_links, :lookup_token_digest

    remove_column :action_links, :access_count
    remove_column :action_links, :last_sent_at
    remove_reference :action_links, :revoked_by, foreign_key: { to_table: :users }
    remove_column :action_links, :revoked_at
    remove_column :action_links, :viewed_user_agent
    remove_column :action_links, :viewed_by_ip
    remove_column :action_links, :viewed_at
    remove_column :action_links, :lookup_token_digest
    rename_column :action_links, :delivery_token, :token
  end

  private

  def lookup_digest_for(token)
    Digest::SHA256.hexdigest("action-link:#{token}")
  end
end
