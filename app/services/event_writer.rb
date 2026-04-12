class EventWriter
  def self.call(...)
    new(...).call
  end

  def initialize(workspace:, event_type:, actor: nil, subject: nil, channel: "system", occurred_at: Time.current, payload: {}, metadata: {}, payload_version: 1)
    @workspace = workspace
    @event_type = event_type
    @actor = actor
    @subject = subject
    @channel = channel
    @occurred_at = occurred_at
    @payload = payload
    @metadata = metadata
    @payload_version = payload_version
  end

  def call
    Event.create!(
      workspace: @workspace,
      event_type: @event_type,
      actor: @actor,
      subject: @subject,
      channel: @channel,
      occurred_at: @occurred_at,
      payload_version: @payload_version,
      payload_jsonb: normalized_payload,
      metadata_jsonb: normalized_metadata,
      immutable_hash: digest
    )
  end

  private

  def normalized_payload
    @payload.deep_stringify_keys
  end

  def normalized_metadata
    @metadata.deep_stringify_keys
  end

  def digest
    Digest::SHA256.hexdigest(
      [
        @workspace.id,
        @event_type,
        @occurred_at.to_f,
        normalized_payload.to_json
      ].join(":")
    )
  end
end
