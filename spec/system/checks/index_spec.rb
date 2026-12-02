# frozen_string_literal: true

require "rails_helper"

RSpec.describe "checks/index", :js do
  def find_check(check)
    Page::Check.find(page, check)
  end

  it "displays active checks in active section" do
    check = create(:check, value: 5)
    sign_in(default_user)

    expect(page).to have_active_check(check.name).and have_no_inactive_checks
  end

  it "displays inactive checks in inactive section" do
    check = create(:check)
    sign_in(default_user)

    expect(page).to have_inactive_check(check.name).and have_no_active_checks
  end

  it "displays checks that are below target in inactive section" do
    check = create(:check, value: 5, target_value: 6)
    sign_in(default_user)

    expect(page).to have_inactive_check(check.name).and have_no_active_checks
  end

  it "displays checks that will become active soon in up next section" do
    check = create(:check, value: 5, target_value: 5, target_delta: 1)
    sign_in(default_user)

    expect(page).to have_up_next_check(check.name).and have_no_inactive_checks
  end

  it "keeps checks that won't become active this week in inactive section" do
    check = create(:check, value: 5, target_value: 20, target_delta: 1)
    sign_in(default_user)

    expect(page).to have_inactive_check(check.name)
  end

  it "shows the day a check will become active" do
    create(:check, value: 5, target_value: 5, target_delta: 1)
    create(:check, value: 5, target_value: 8, target_delta: 1)
    sign_in(default_user)

    expect(page).to have_text("Active tomorrow")
      .and have_text("Active #{(Time.zone.today + 4).strftime("%a")}")
  end

  it "shows why a check couldn't be refreshed" do
    create(:check, refresh_error: "Couldn't find this in Trello.")
    sign_in(default_user)

    expect(page).to have_text("Couldn't find this in Trello.")
  end

  it "links to reconnect a connection that lost access" do
    integration = create(:trello_integration, needs_reconnect: true)
    create(:check, integration:)
    sign_in(default_user)

    click_on("Reconnect")

    expect(page).to have_heading("Connect Trello")
  end

  it "links to the edit checks page" do
    check = create(:check)
    sign_in(default_user)

    find_check(check).edit_icon.click

    expect(page).to have_heading("Edit check").and have_text(check.name)
  end

  it "has a button to open active checks, leaving out manual ones" do
    create(:check, value: 5)
    create(:manual_check, value: 5)
    sign_in(default_user)

    button = find_button("Open all")

    expect(button["data-open-tabs-urls-value"]).to eq(["/test"].to_json)
  end

  it "has no button to open checks when only manual ones are active" do
    check = create(:manual_check, value: 5)
    sign_in(default_user)

    expect(page).to have_active_check(check.name).and have_no_button("Open all")
  end

  it "allows refreshing checks" do
    Test::Check.next_values << 52
    check = create(:check)
    sign_in(default_user)

    find_check(check).refresh_icon.click

    expect(page).to have_active_check(check.name)
  end

  it "allows lowering the target of one check" do
    checks = create_pair(:check, value: 5, target_value: 5, target_delta: 1)
    sign_in(default_user)

    click_on("Lower target for #{checks.second.name}")

    expect(page).to have_active_check(checks.second.name)
      .and have_up_next_check(checks.first.name)
  end

  it "allows lowering all targets when no active checks" do
    checks = create_pair(:check, value: 5, target_value: 5, target_delta: 1)
    sign_in(default_user)

    click_on("Lower all targets")

    expect(page).to have_active_check(checks.first.name)
      .and have_active_check(checks.second.name)
  end
end
