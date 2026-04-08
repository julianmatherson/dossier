module DossierSeeds
  module Builders
    class UserBuilder
      include Helpers::RecordHelpers

      def initialize(summary:, password:)
        @summary = summary
        @password = password
      end

      def seed_workspace_users!(bundle)
        org_spec = bundle.spec
        named_users = org_spec.fetch(:named_team)
        named_users.each do |user_spec|
          seed_workspace_user!(bundle:, user_spec: user_spec)
        end

        org_spec.fetch(:generated_team_counts).each do |role_name, count|
          count.times do |index|
            first_name = Data::Catalog::FIRST_NAMES[(index * 2 + org_spec.fetch(:calendar_offset)) % Data::Catalog::FIRST_NAMES.length]
            last_name = Data::Catalog::LAST_NAMES[(index * 3 + org_spec.fetch(:calendar_offset)) % Data::Catalog::LAST_NAMES.length]
            email = "#{role_name}#{index + 2}@#{org_spec.fetch(:email_domain)}"

            seed_workspace_user!(
              bundle: bundle,
              user_spec: {
                email: email,
                first_name: first_name,
                last_name: last_name,
                role: role_name
              }
            )
          end
        end

        seed_privileged_security_history!(bundle)
      end

      def seed_global_users!(bundles)
        Data::Catalog.global_users.each do |user_spec|
          user = ensure_user!(
            email: user_spec.fetch(:email),
            first_name: user_spec.fetch(:first_name),
            last_name: user_spec.fetch(:last_name),
            password: password,
            system_role: user_spec.fetch(:system_role),
            time_zone: Data::Catalog::DEFAULT_TIME_ZONE,
            mfa_enabled_at: user_spec[:mfa_enabled] ? 9.months.ago : nil,
            mfa_delivery_method: "email",
            privileged_failed_attempts: user_spec[:privileged_locked] ? User::PRIVILEGED_LOCKOUT_THRESHOLD : 0,
            privileged_locked_until_at: user_spec[:privileged_locked] ? 2.hours.from_now : nil
          )

          bundles.each do |bundle|
            membership_role = bundle.roles.fetch(:admin)
            upsert_record!(
              Membership,
              { user: user, account: bundle.account, workspace: bundle.workspace },
              role: membership_role,
              status: "active",
              last_active_at: 15.minutes.ago
            )
          end

          summary.fetch(:demo_accounts) << {
            group: "Global",
            email: user.email,
            label: user_spec.fetch(:label)
          }
        end
      end

      private

      attr_reader :summary, :password

      def seed_workspace_user!(bundle:, user_spec:)
        user = ensure_user!(
          email: user_spec.fetch(:email),
          first_name: user_spec.fetch(:first_name),
          last_name: user_spec.fetch(:last_name),
          password: password,
          system_role: :member,
          time_zone: bundle.spec.fetch(:time_zone),
          mfa_enabled_at: user_spec[:mfa_enabled] ? 6.months.ago : nil,
          mfa_delivery_method: "email",
          privileged_failed_attempts: user_spec[:privileged_locked] ? User::PRIVILEGED_LOCKOUT_THRESHOLD : 0,
          privileged_locked_until_at: user_spec[:privileged_locked] ? 2.hours.from_now : nil
        )

        membership = upsert_record!(
          Membership,
          { user: user, account: bundle.account, workspace: bundle.workspace },
          role: bundle.roles.fetch(user_spec.fetch(:role).to_sym),
          status: user_spec.fetch(:status, "active"),
          invited_at: invited_at_for(user_spec),
          last_active_at: user_spec.fetch(:status, "active") == "active" ? (user_spec[:last_active_at] || randless_last_active(bundle)) : nil
        )

        configure_reset_state!(user) if user.email == Data::Catalog::RESET_EMAIL
        bundle.users[user_spec.fetch(:role).to_sym] << user
        bundle.users[:all] << user

        summary.fetch(:demo_accounts) << {
          group: bundle.spec.fetch(:name),
          email: user.email,
          label: user_spec[:label] || "#{membership.role.name} #{membership.status}"
        }

        user
      end

      def configure_reset_state!(user)
        raw_token = Data::Catalog.reset_token_for(user.email)
        digest = Devise.token_generator.digest(User, :reset_password_token, raw_token)
        user.update_columns(
          reset_password_token: digest,
          reset_password_sent_at: 2.days.ago,
          updated_at: Time.current
        )
      end

      def seed_privileged_security_history!(bundle)
        privileged_users = bundle.users[:owner] + bundle.users[:admin].take(1)
        privileged_users.each_with_index do |user, index|
          raw_token = "#{bundle.spec.fetch(:workspace_slug)}-#{user.email.parameterize}-session"
          extra_token = "#{bundle.spec.fetch(:workspace_slug)}-#{user.email.parameterize}-stale"
          active_session = ensure_user_session!(
            user: user,
            raw_token: raw_token,
            attributes: {
              ip_address: "198.51.100.#{index + 10}",
              user_agent: "Seeded Chrome",
              mfa_verified_at: user.requires_mfa? ? 10.days.ago : nil,
              signed_in_at: 10.days.ago,
              last_seen_at: 1.hour.ago
            }
          )
          revoked_session = ensure_user_session!(
            user: user,
            raw_token: extra_token,
            attributes: {
              ip_address: "198.51.100.#{index + 30}",
              user_agent: "Seeded Safari",
              mfa_verified_at: user.requires_mfa? ? 40.days.ago : nil,
              signed_in_at: 45.days.ago,
              last_seen_at: 42.days.ago,
              revoked_at: 41.days.ago,
              revoked_by: user
            }
          )

          seed_security_audit!(bundle:, user:, auditable: active_session, action: "login", timestamp: 10.days.ago)
          seed_security_audit!(bundle:, user:, auditable: user, action: "mfa_enrolled", timestamp: 9.days.ago) if user.requires_mfa?
          seed_security_audit!(bundle:, user:, auditable: revoked_session, action: "session_revoked", timestamp: 41.days.ago)
          seed_security_audit!(bundle:, user:, auditable: revoked_session, action: "logout", timestamp: 41.days.ago)
        end
      end

      def seed_security_audit!(bundle:, user:, auditable:, action:, timestamp:)
        entry = bundle.workspace.audit_entries.find_or_initialize_by(
          auditable: auditable,
          action: action,
          user: user
        )
        entry.changes_jsonb = { "seeded" => true, "action" => action }
        persist_record!(entry, created_at: timestamp, updated_at: timestamp)
      end

      def invited_at_for(user_spec)
        return nil if user_spec.fetch(:status, "active") != "invited"

        user_spec[:invited_at] || user_spec.fetch(:invited_at_days_ago, 5).days.ago
      end

      def randless_last_active(bundle)
        (bundle.spec.fetch(:calendar_offset) + 1).hours.ago
      end
    end
  end
end
