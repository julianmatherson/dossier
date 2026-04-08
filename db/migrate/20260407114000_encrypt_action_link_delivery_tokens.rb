class EncryptActionLinkDeliveryTokens < ActiveRecord::Migration[8.1]
  class MigrationActionLink < ApplicationRecord
    self.table_name = "action_links"
  end

  def up
    MigrationActionLink.find_each do |action_link|
      raw_token = decrypt_or_plaintext(action_link.delivery_token)
      next if raw_token.blank?

      action_link.update_columns(delivery_token: encrypt_token(raw_token))
    end
  end

  def down
    MigrationActionLink.find_each do |action_link|
      raw_token = decrypt_or_plaintext(action_link.delivery_token)
      next if raw_token.blank?

      action_link.update_columns(delivery_token: raw_token)
    end
  end

  private

  def encryptor
    secret = Rails.application.secret_key_base
    key = ActiveSupport::KeyGenerator.new(secret).generate_key("action-link-token", ActiveSupport::MessageEncryptor.key_len)
    ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm")
  end

  def encrypt_token(value)
    encryptor.encrypt_and_sign(value)
  end

  def decrypt_or_plaintext(value)
    return if value.blank?

    encryptor.decrypt_and_verify(value)
  rescue ActiveSupport::MessageEncryptor::InvalidMessage
    value
  end
end
