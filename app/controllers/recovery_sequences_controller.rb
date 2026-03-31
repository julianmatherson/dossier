class RecoverySequencesController < AuthenticatedController
  def index
    @recovery_sequences = current_workspace.recovery_sequences.includes(:subject).order(updated_at: :desc)
  end
end
