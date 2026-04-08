require "rails_helper"

RSpec.describe "Recovery sequence modals", type: :system do
  before do
    driven_by(:selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ])
  end

  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, account: account) }
  let(:user) { create(:user) }
  let!(:membership) { create(:membership, user: user, account: account, workspace: workspace, role: role) }
  let!(:customer) { create(:customer, workspace: workspace, created_by: user, name: "Harper Lane Homes") }
  let!(:job) { create(:job, workspace: workspace, customer: customer, owner: user, title: "Luxury listing package") }
  let!(:invoice) { create(:invoice, workspace: workspace, customer: customer, job: job, number: "INV-2048") }
  let!(:recovery_sequence) do
    create(
      :recovery_sequence,
      workspace: workspace,
      subject: invoice,
      sequence_type: "deposit_follow_up",
      metadata_jsonb: {
        "owner" => "ops.lead@example.com",
        "cadence" => "same-day retry"
      }
    )
  end

  before do
    login_as(user, scope: :user)
  end

  it "renders without horizontal overflow and closes from the shared button" do
    browser = page.driver.browser
    browser.execute_cdp("Network.enable")
    browser.execute_cdp("Network.clearBrowserCache")
    browser.execute_cdp("Network.clearBrowserCookies")

    visit workspace_recovery_sequences_path(workspace_slug: workspace.slug)

    if page.has_css?(".page-tutorial", visible: true, wait: 1)
      find(".page-tutorial__close").click
      expect(page).to have_no_css(".page-tutorial", visible: true)
    end

    click_link "Deposit follow up"

    expect(page).to have_css(".app-modal", visible: true)
    expect(page).to have_css(".app-modal__dialog", text: /sequence payload/i)

    dialog_metrics = page.evaluate_script(<<~JS)
      (() => {
        const dialog = document.querySelector(".app-modal__dialog")

        return {
          clientWidth: dialog.clientWidth,
          scrollWidth: dialog.scrollWidth
        }
      })()
    JS

    expect(dialog_metrics["scrollWidth"]).to be <= (dialog_metrics["clientWidth"] + 1)

    click_button "Close"

    expect(page).to have_no_css(".app-modal", visible: true)
  end
end
