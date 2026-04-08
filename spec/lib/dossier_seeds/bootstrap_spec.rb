require "rails_helper"
require Rails.root.join("db/seeds/bootstrap")

RSpec.describe DossierSeeds::Bootstrap do
  def tracked_counts
    {
      accounts: Account.count,
      workspaces: Workspace.count,
      users: User.count,
      memberships: Membership.count,
      customers: Customer.count,
      jobs: Job.count,
      appointments: Appointment.count,
      invoices: Invoice.count,
      policy_acknowledgments: PolicyAcknowledgment.count,
      action_links: ActionLink.count,
      testimonial_requests: TestimonialRequest.count,
      testimonials: Testimonial.count,
      cases: CaseRecord.count,
      events: Event.count
    }
  end

  it "seeds a deterministic minimal demo profile without creating duplicate records on rerun" do
    first_output = StringIO.new
    first_summary = described_class.new(profile: :minimal, io: first_output).call
    baseline_counts = tracked_counts

    second_output = StringIO.new
    second_summary = described_class.new(profile: :minimal, io: second_output).call

    expect(tracked_counts).to eq(baseline_counts)
    expect(second_summary.slice(:customer_count, :appointment_count, :invoice_count, :event_count)).to eq(
      first_summary.slice(:customer_count, :appointment_count, :invoice_count, :event_count)
    )

    northstar = Workspace.find_by!(slug: "northstar-detail-hq")
    limited_user = User.find_by!(email: "readonly@northstar-detail.com")
    platform_owner = User.find_by!(email: "owner@dossier-demo.com")

    expect(first_summary[:customer_count]).to be >= 40
    expect(first_summary[:user_count]).to be >= 20
    expect(first_summary[:date_span]).to match(/\A\d{4}-\d{2}-\d{2} to \d{4}-\d{2}-\d{2}\z/)
    expect(northstar.customers.count).to be >= 20
    expect(northstar.memberships.invited.exists?).to be(true)
    expect(northstar.memberships.suspended.exists?).to be(true)
    expect(limited_user.memberships.find_by!(workspace: northstar).role.key).to eq("viewer")
    expect(platform_owner).to be_platform_admin
    expect(platform_owner.memberships.where(workspace: Workspace.all).count).to eq(3)
    expect(Appointment.where("starts_at > ?", Time.current)).to exist
    expect(Event.minimum(:occurred_at)).to be <= 11.months.ago
    expect(first_output.string).to include("Dossier demo seed complete")
    expect(first_output.string).to include("admin@northstar-detail.com")
    expect(second_output.string).to include("owner@dossier-demo.com")
  end
end
