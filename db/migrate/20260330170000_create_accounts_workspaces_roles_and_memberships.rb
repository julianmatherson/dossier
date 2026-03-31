class CreateAccountsWorkspacesRolesAndMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.string :status, null: false, default: "active"
      t.text :onboarding_notes

      t.timestamps
    end
    add_index :accounts, :slug, unique: true

    create_table :workspaces do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.string :slug, null: false
      t.string :vertical
      t.string :time_zone, null: false, default: "Central Time (US & Canada)"
      t.string :status, null: false, default: "active"
      t.jsonb :settings, null: false, default: {}

      t.timestamps
    end
    add_index :workspaces, [ :account_id, :slug ], unique: true

    create_table :roles do |t|
      t.references :account, null: false, foreign_key: true
      t.string :key, null: false
      t.string :name, null: false
      t.boolean :system, null: false, default: false
      t.jsonb :permissions_jsonb, null: false, default: {}

      t.timestamps
    end
    add_index :roles, [ :account_id, :key ], unique: true

    create_table :memberships do |t|
      t.references :user, null: false, foreign_key: true
      t.references :account, null: false, foreign_key: true
      t.references :workspace, null: false, foreign_key: true
      t.references :role, null: false, foreign_key: true
      t.string :status, null: false, default: "active"
      t.datetime :invited_at
      t.datetime :last_active_at

      t.timestamps
    end
    add_index :memberships, [ :user_id, :workspace_id ], unique: true
  end
end
