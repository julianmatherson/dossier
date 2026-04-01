module Onboarding
  class ProvisionWorkspace
    DEFAULT_TIME_ZONE = "Central Time (US & Canada)"

    ROLE_TEMPLATES = [
      { key: "owner", name: "Owner", permissions_jsonb: { all: true } },
      { key: "operator", name: "Operator", permissions_jsonb: { customers: true, jobs: true, appointments: true } }
    ].freeze

    def self.call(...)
      new(...).call
    end

    def initialize(user:, business_name:, workspace_name: nil, time_zone: nil)
      @user = user
      @business_name = business_name.to_s.strip
      @workspace_name = workspace_name.to_s.strip
      @time_zone = time_zone.presence || user.time_zone.presence || DEFAULT_TIME_ZONE
    end

    def call
      account = Account.create!(
        name: business_name,
        slug: next_account_slug(business_name),
        status: "trialing",
        onboarding_notes: "Created from self-serve signup."
      )

      roles = ROLE_TEMPLATES.each_with_object({}) do |template, collection|
        role = account.roles.create!(
          key: template.fetch(:key),
          name: template.fetch(:name),
          system: true,
          permissions_jsonb: template.fetch(:permissions_jsonb)
        )
        collection[role.key] = role
      end

      workspace = account.workspaces.create!(
        name: resolved_workspace_name,
        slug: next_workspace_slug(account, resolved_workspace_name),
        time_zone: @time_zone
      )

      Membership.create!(
        user: @user,
        account: account,
        workspace: workspace,
        role: roles.fetch("owner"),
        status: "active",
        last_active_at: Time.current
      )
    end

    private

    def business_name
      @business_name.presence || "#{@user.full_name} Account"
    end

    def resolved_workspace_name
      @workspace_name.presence || business_name
    end

    def next_account_slug(name)
      base = base_slug_for(name)
      slug = base
      suffix = 2

      while Account.exists?(slug: slug)
        slug = "#{base}-#{suffix}"
        suffix += 1
      end

      slug
    end

    def next_workspace_slug(account, name)
      base = base_slug_for(name)
      slug = base
      suffix = 2

      while account.workspaces.exists?(slug: slug)
        slug = "#{base}-#{suffix}"
        suffix += 1
      end

      slug
    end

    def base_slug_for(value)
      value.to_s.parameterize.presence || "dossier"
    end
  end
end
