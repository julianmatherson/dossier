class CreateAiProviderCredentials < ActiveRecord::Migration[8.1]
  def change
    create_table :ai_provider_credentials do |t|
      t.references :workspace, null: false, foreign_key: true, index: { unique: true }
      t.text :api_key_ciphertext
      t.string :api_key_last4
      t.string :local_endpoint

      t.timestamps
    end
  end
end
