class SplitPlatformRolesAndExpandCases < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE users
      SET system_role = 0
      WHERE system_role IS NULL OR system_role IN (0, 2)
    SQL

    change_column_default :users, :system_role, from: nil, to: 0
    change_column_null :users, :system_role, false, 0

    add_reference :cases, :invoice, foreign_key: true
    add_reference :cases, :appointment, foreign_key: true
    add_reference :cases, :assignee, foreign_key: { to_table: :users }
    add_column :cases, :case_type, :string, null: false, default: "general"
    add_column :cases, :outcome, :string, null: false, default: "pending"
    add_column :cases, :due_at, :datetime
    add_column :cases, :evidence_requirements_jsonb, :jsonb, null: false, default: []
  end

  def down
    remove_column :cases, :evidence_requirements_jsonb
    remove_column :cases, :due_at
    remove_column :cases, :outcome
    remove_column :cases, :case_type
    remove_reference :cases, :assignee, foreign_key: { to_table: :users }
    remove_reference :cases, :appointment, foreign_key: true
    remove_reference :cases, :invoice, foreign_key: true

    change_column_null :users, :system_role, true
    change_column_default :users, :system_role, from: 0, to: nil
  end
end
