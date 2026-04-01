require "rails_helper"

RSpec.describe "Page tutorials", type: :system do
  before do
    driven_by(:selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ])
  end

  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, account: account) }
  let(:user) { create(:user) }

  before do
    create(:membership, user: user, account: account, workspace: workspace, role: role)
    login_as(user, scope: :user)
  end

  it "dismisses the dashboard tutorial and lets the user reopen it" do
    visit dashboard_path

    expect(page).to have_css(".page-tutorial", visible: true)

    click_button "Got it"

    expect(page).to have_no_css(".page-tutorial", visible: true)

    click_button "Page guide"

    expect(page).to have_css(".page-tutorial", visible: true)

    click_button "Close"

    expect(page).to have_no_css(".page-tutorial", visible: true)
  end
end
