module DossierSeeds
  module Helpers
    module RecordHelpers
      private

      def upsert_record!(scope_or_class, lookup, attributes = {})
        record = scope_or_class.find_or_initialize_by(lookup)
        persist_record!(record, attributes)
      end

      def ensure_user!(email:, password:, **attributes)
        timestamp_attributes = attributes.slice(:created_at, :updated_at)
        assignable_attributes = attributes.except(:created_at, :updated_at)

        user = User.find_or_initialize_by(email: email)
        password_needs_refresh = user.new_record? || !user.valid_password?(password)

        user.assign_attributes(assignable_attributes)
        if password_needs_refresh
          user.password = password
          user.password_confirmation = password
        end

        persist_record!(user, timestamp_attributes)
      end

      def ensure_action_link!(workspace:, raw_token:, attributes:)
        token_digest = ActionLink.digest_for(raw_token)
        timestamp_attributes = attributes.slice(:created_at, :updated_at)
        assignable_attributes = attributes.except(:created_at, :updated_at)

        action_link = workspace.action_links.find_or_initialize_by(lookup_token_digest: token_digest)
        action_link.token = raw_token if action_link.new_record? || action_link.delivery_token.blank?
        action_link.assign_attributes(assignable_attributes)

        persist_record!(action_link, timestamp_attributes)
      end

      def ensure_user_session!(user:, raw_token:, attributes:)
        timestamp_attributes = attributes.slice(:created_at, :updated_at)
        assignable_attributes = attributes.except(:created_at, :updated_at)

        session = user.user_sessions.find_or_initialize_by(
          session_token_digest: UserSession.digest_for(raw_token)
        )
        session.assign_attributes(assignable_attributes)

        persist_record!(session, timestamp_attributes)
      end

      def ensure_event!(workspace:, seed_key:, subject:, event_type:, occurred_at:, actor: nil, channel: "system", payload: {})
        event = workspace.events.where("metadata_jsonb ->> 'seed_key' = ?", seed_key).first_or_initialize
        event.assign_attributes(
          actor: actor,
          subject: subject,
          event_type: event_type,
          channel: channel,
          occurred_at: occurred_at,
          payload_version: 1,
          payload_jsonb: payload.deep_stringify_keys,
          metadata_jsonb: { "seed_key" => seed_key },
          immutable_hash: Digest::SHA256.hexdigest(
            [
              workspace.id,
              event_type,
              occurred_at.to_f,
              payload.deep_stringify_keys.to_json
            ].join(":")
          )
        )

        persist_record!(event, created_at: occurred_at, updated_at: occurred_at)
      end

      def ensure_action_link_access_log!(action_link:, accessed_at:, request_kind:, outcome:, ip_address:, user_agent:)
        access_log = action_link.access_logs.find_or_initialize_by(
          request_kind: request_kind,
          outcome: outcome,
          accessed_at: accessed_at,
          ip_address: ip_address
        )
        access_log.user_agent = user_agent

        persist_record!(access_log, created_at: accessed_at, updated_at: accessed_at)
      end

      def persist_record!(record, attributes = {})
        timestamp_attributes = attributes.slice(:created_at, :updated_at)
        assignable_attributes = attributes.except(:created_at, :updated_at)

        record.assign_attributes(assignable_attributes)
        changed = record.new_record? || record.changed?
        record.save! if changed
        apply_timestamps!(record, timestamp_attributes)
        record
      end

      def apply_timestamps!(record, attributes)
        updates = {}
        updates[:created_at] = attributes[:created_at] if attributes[:created_at].present? && record.has_attribute?(:created_at)
        updates[:updated_at] = attributes[:updated_at] if attributes[:updated_at].present? && record.has_attribute?(:updated_at)
        return if updates.empty?
        return if updates.all? { |column, value| record.public_send(column) == value }

        record.update_columns(updates)
      end
    end
  end
end
