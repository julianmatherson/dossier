class RecoverySequencesController < AuthenticatedController
  require_workspace_permission :recovery

  before_action :set_recovery_sequence, only: [ :show, :edit, :update, :destroy ]

  def index
    @recovery_sequences = current_workspace.recovery_sequences.includes(:subject).order(updated_at: :desc)
  end

  def show
  end

  def edit
  end

  def update
    if @recovery_sequence.update(recovery_sequence_params)
      record_audit!(auditable: @recovery_sequence, action: "recovery_sequence_updated", changes: @recovery_sequence.saved_changes) if @recovery_sequence.saved_changes.present?
      redirect_to workspace_recovery_sequence_path(workspace_slug: current_workspace.slug, id: @recovery_sequence), notice: "Recovery sequence updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    snapshot = @recovery_sequence.attributes
    @recovery_sequence.destroy!
    record_audit!(auditable: @recovery_sequence, action: "recovery_sequence_deleted", changes: snapshot)
    redirect_to workspace_recovery_sequences_path(workspace_slug: current_workspace.slug), notice: "Recovery sequence deleted."
  end

  private

  def set_recovery_sequence
    @recovery_sequence = current_workspace.recovery_sequences.includes(:subject).find(params[:id])
  end

  def recovery_sequence_params
    params.require(:recovery_sequence).permit(:sequence_type, :status, :started_at, :stopped_at, :last_step_at)
  end
end
