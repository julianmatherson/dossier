module Users
  class RegistrationsController < Devise::RegistrationsController
    def new
      build_resource({})
      resource.time_zone ||= helpers.time_zone_default
      respond_with resource
    end

    def create
      build_resource(sign_up_params)
      resource.system_role = :member
      resource.time_zone = resource.time_zone.presence || helpers.time_zone_default

      validate_signup_context(resource)

      if resource.errors.any?
        clean_up_passwords resource
        set_minimum_password_length
        respond_with(resource)
        return
      end

      membership = nil

      ActiveRecord::Base.transaction do
        resource.save!
        membership = Onboarding::ProvisionWorkspace.call(
          user: resource,
          business_name: resource.business_name,
          workspace_name: resource.workspace_name,
          time_zone: resource.time_zone
        )
      end

      yield resource if block_given?

      if resource.active_for_authentication?
        set_flash_message! :notice, :signed_up
        sign_up(resource_name, resource)
        session[:membership_id] = membership.id if membership.present?
        session[:last_seen_at] = Time.current.to_i
        respond_with resource, location: after_sign_up_path_for(resource)
      else
        expire_data_after_sign_in!
        respond_with resource, location: after_inactive_sign_up_path_for(resource)
      end
    rescue ActiveRecord::RecordInvalid => error
      resource.errors.add(:base, error.record.errors.full_messages.to_sentence) unless error.record == resource
      clean_up_passwords resource
      set_minimum_password_length
      respond_with resource
    end

    private

    def sign_up_params
      params.require(:user).permit(
        :first_name,
        :last_name,
        :business_name,
        :workspace_name,
        :time_zone,
        :email,
        :password,
        :password_confirmation
      )
    end

    def validate_signup_context(resource)
      resource.valid?
      resource.errors.add(:business_name, "can't be blank") if resource.business_name.blank?
    end
  end
end
