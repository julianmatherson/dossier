module Ai
  class SourceResolver
    def self.call(...)
      new(...).call
    end

    def initialize(workspace:, source_type:, source_id:)
      @workspace = workspace
      @source_type = source_type
      @source_id = source_id
    end

    def call
      return if @source_type.blank? || @source_id.blank?

      klass = @source_type.safe_constantize
      return if klass.blank? || !klass.reflect_on_association(:workspace)

      klass.find_by(id: @source_id, workspace_id: @workspace.id)
    end
  end
end
