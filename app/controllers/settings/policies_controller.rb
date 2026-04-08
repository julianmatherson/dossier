module Settings
  class PoliciesController < AuthenticatedController
    require_workspace_permission :policies

    before_action :set_policy_template, only: [ :show, :edit, :update, :destroy, :request_signature, :create_signature_request ]
    before_action :load_policy_request_form_collections, only: [ :request_signature, :create_signature_request ]

    def index
      @policy_templates = current_workspace.policy_templates.with_attached_source_document.order(active: :desc, updated_at: :desc)
    end

    def new
      @policy_template = current_workspace.policy_templates.new(active: true, version: 1, content_mode: :form)
    end

    def show
      load_recent_acknowledgments
    end

    def create
      @policy_template = current_workspace.policy_templates.new(policy_template_params)

      if @policy_template.save
        record_audit!(auditable: @policy_template, action: "policy_template_created", changes: @policy_template.attributes)
        redirect_to workspace_settings_policy_path(workspace_slug: current_workspace.slug, id: @policy_template), notice: "Policy created."
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @policy_template.update(policy_template_params)
        record_audit!(auditable: @policy_template, action: "policy_template_updated", changes: @policy_template.saved_changes) if @policy_template.saved_changes.present?
        redirect_to workspace_settings_policy_path(workspace_slug: current_workspace.slug, id: @policy_template), notice: "Policy updated."
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      snapshot = @policy_template.attributes
      @policy_template.destroy!
      record_audit!(auditable: @policy_template, action: "policy_template_deleted", changes: snapshot)
      redirect_to workspace_settings_policies_path(workspace_slug: current_workspace.slug), notice: "Policy deleted."
    rescue ActiveRecord::DeleteRestrictionError
      redirect_to workspace_settings_policy_path(workspace_slug: current_workspace.slug, id: @policy_template), alert: "Policies with acknowledgment history cannot be deleted."
    end

    def request_signature
      @policy_request_values = default_policy_request_values
      load_recent_acknowledgments
    end

    def create_signature_request
      @policy_request_values = default_policy_request_values.merge(policy_request_params.to_h)
      customer = current_workspace.customers.find(@policy_request_values.fetch("customer_id"))
      appointment = find_policy_request_appointment(@policy_request_values["appointment_id"])

      if appointment.present? && appointment.customer_id != customer.id
        @policy_request_errors = [ "Appointment must belong to the selected customer." ]
        load_recent_acknowledgments
        return render :request_signature, status: :unprocessable_content
      end

      sent_to = @policy_request_values["sent_to"].presence || customer.email
      expires_at = parse_policy_request_expiry(@policy_request_values["expires_at"])

      @policy_acknowledgment = nil

      PolicyAcknowledgment.transaction do
        @policy_acknowledgment = current_workspace.policy_acknowledgments.create!(
          policy_template: @policy_template,
          customer: customer,
          appointment: appointment,
          policy_snapshot_jsonb: @policy_template.build_policy_snapshot
        )

        if @policy_template.source_document.attached?
          @policy_acknowledgment.source_document.attach(@policy_template.source_document.blob)
        end

        action_link = current_workspace.action_links.create!(
          action_type: "policy_acknowledgment",
          subject: @policy_acknowledgment,
          expires_at: expires_at,
          sent_to: sent_to,
          last_sent_at: Time.current
        )

        @policy_acknowledgment.update!(action_link: action_link)
      end

      record_audit!(
        auditable: @policy_acknowledgment,
        action: "policy_acknowledgment_requested",
        changes: @policy_acknowledgment.attributes.merge(
          "sent_to" => sent_to,
          "expires_at" => expires_at
        )
      )

      redirect_to workspace_settings_policy_path(workspace_slug: current_workspace.slug, id: @policy_template), notice: "Signing link created."
    rescue ActiveRecord::RecordInvalid => error
      @policy_request_errors = Array(error.record&.errors&.full_messages).presence || [ "Unable to create the signing link." ]
      load_recent_acknowledgments
      render :request_signature, status: :unprocessable_content
    rescue ActiveRecord::RecordNotFound, KeyError
      @policy_request_errors = [ "Select a valid customer before creating a signing link." ]
      load_recent_acknowledgments
      render :request_signature, status: :unprocessable_content
    end

    private

    def set_policy_template
      @policy_template = current_workspace.policy_templates.with_attached_source_document.find(params[:id])
    end

    def load_recent_acknowledgments
      @recent_policy_acknowledgments = @policy_template.policy_acknowledgments
        .includes(:customer, :appointment, :action_link)
        .with_attached_source_document
        .order(created_at: :desc)
        .limit(8)
    end

    def load_policy_request_form_collections
      @customers = current_workspace.customers.order(:name)
      @appointments = current_workspace.appointments.includes(:customer, :job).order(starts_at: :desc)
    end

    def policy_template_params
      params.require(:policy_template).permit(:name, :category, :version, :active, :content_mode, :body, :source_document)
    end

    def policy_request_params
      params.require(:policy_request).permit(:customer_id, :appointment_id, :sent_to, :expires_at)
    end

    def default_policy_request_values
      {
        "customer_id" => "",
        "appointment_id" => "",
        "sent_to" => "",
        "expires_at" => 7.days.from_now.change(hour: 17, min: 0).strftime("%Y-%m-%dT%H:%M")
      }
    end

    def find_policy_request_appointment(appointment_id)
      return if appointment_id.blank?

      current_workspace.appointments.find(appointment_id)
    end

    def parse_policy_request_expiry(value)
      return if value.blank?

      Time.zone.parse(value)
    end
  end
end
