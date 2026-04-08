module Users
  class SessionsController < Devise::SessionsController
    def create
      user = User.find_by(email: sign_in_params[:email].to_s.downcase.strip)

      if user&.privileged_locked?
        self.resource = resource_class.new(email: sign_in_params[:email])
        clean_up_passwords resource
        flash.now[:alert] = "This privileged account is temporarily locked. Try again after #{helpers.l(user.privileged_locked_until_at, format: :short)}."
        render :new, status: :unprocessable_entity
        return
      end

      self.resource = warden.authenticate(auth_options)

      unless resource
        self.resource = resource_class.new(email: sign_in_params[:email])
        clean_up_passwords resource
        flash.now[:alert] = "Invalid email or password."
        render :new, status: :unprocessable_entity
        return
      end

      if resource.requires_mfa?
        issue_pending_mfa!(resource)
        redirect_to new_user_mfa_challenge_path, notice: (resource.mfa_enrolled? ? "Enter the security code we emailed you." : "Verify the emailed code to enroll MFA for this privileged account.")
        return
      end

      issue_authenticated_session!(resource)
      respond_with resource, location: after_sign_in_path_for(resource)
    end

    def destroy
      if current_user.present?
        current_user_session&.sign_out!

        if current_user_session.present?
          SecurityAuditor.log_for_user_workspaces(
            user: current_user,
            auditable: current_user_session,
            action: "logout",
            changes: { signed_out_at: current_user_session.signed_out_at },
            actor: current_user
          )
        end
      end

      Current.user_session = nil
      session.delete(:user_session_token)

      super
    end

    private

    def issue_pending_mfa!(user)
      code = user.issue_mfa_code!
      SecurityMailer.privileged_mfa_code(user: user, code: code).deliver_now
      session[:pending_mfa_user_id] = user.id
      session.delete(:user_session_token)
      Current.user_session = nil
    end
  end
end
