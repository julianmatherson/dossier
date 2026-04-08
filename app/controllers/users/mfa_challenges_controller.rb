module Users
  class MfaChallengesController < ApplicationController
    before_action :set_pending_user
    before_action :ensure_mfa_code!, only: :new

    def new
      @mfa_mode = @pending_user.mfa_enrolled? ? "verification" : "enrollment"
    end

    def create
      @mfa_mode = @pending_user.mfa_enrolled? ? "verification" : "enrollment"

      if @pending_user.privileged_locked?
        clear_pending_user!
        redirect_to new_user_session_path, alert: "This privileged account is temporarily locked. Try again later."
        return
      end

      if @pending_user.valid_mfa_code?(params[:mfa_code])
        enrolled_now = !@pending_user.mfa_enrolled?
        @pending_user.enable_mfa! if enrolled_now
        @pending_user.clear_mfa_code!
        clear_pending_user!

        if enrolled_now
          SecurityAuditor.log_for_user_workspaces(
            user: @pending_user,
            auditable: @pending_user,
            action: "mfa_enrolled",
            changes: { mfa_enabled_at: @pending_user.mfa_enabled_at, mfa_delivery_method: @pending_user.mfa_delivery_method },
            actor: @pending_user
          )
        end

        issue_authenticated_session!(@pending_user, mfa_verified_at: Time.current)
        redirect_to dashboard_path, notice: (enrolled_now ? "MFA is now active for this privileged account." : "MFA verified.")
        return
      end

      @pending_user.record_failed_privileged_attempt!
      flash.now[:alert] = if @pending_user.privileged_locked?
        "Too many invalid security codes. This privileged account is locked until #{helpers.l(@pending_user.privileged_locked_until_at, format: :short)}."
      else
        "Enter the current six-digit code we emailed you."
      end
      render :new, status: :unprocessable_entity
    end

    def resend
      if @pending_user.privileged_locked?
        clear_pending_user!
        redirect_to new_user_session_path, alert: "This privileged account is temporarily locked. Try again later."
        return
      end

      code = @pending_user.issue_mfa_code!
      SecurityMailer.privileged_mfa_code(user: @pending_user, code: code).deliver_now
      redirect_to new_user_mfa_challenge_path, notice: "A fresh security code is on its way."
    end

    private

    def set_pending_user
      @pending_user = User.find_by(id: session[:pending_mfa_user_id])
      return if @pending_user.present?

      redirect_to new_user_session_path, alert: "Start by signing in with your email and password."
    end

    def ensure_mfa_code!
      return if @pending_user.mfa_code_expires_at.present? && @pending_user.mfa_code_expires_at.future?

      code = @pending_user.issue_mfa_code!
      SecurityMailer.privileged_mfa_code(user: @pending_user, code: code).deliver_now
    end

    def clear_pending_user!
      session.delete(:pending_mfa_user_id)
    end
  end
end
