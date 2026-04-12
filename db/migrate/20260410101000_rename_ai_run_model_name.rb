class RenameAiRunModelName < ActiveRecord::Migration[8.1]
  def change
    rename_column :ai_runs, :model_name, :provider_model
  end
end
