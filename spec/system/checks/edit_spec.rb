# frozen_string_literal: true

require "rails_helper"

RSpec.describe "checks/edit", :js do
  def find_check(check)
    Page::Check.find(page, check)
  end

  def update_check(check, **params)
    visit(edit_check_path(check))

    params.each { |field, value| fill_in(field, with: value) }

    click_on("Save changes")
  end

  def move_check(check, to:)
    visit(edit_check_path(check))
    select(to, from: "Group")
    click_on("Save changes")
  end

  def pick_new_group(check)
    visit(edit_check_path(check))
    select("New group…", from: "Group")
  end

  def move_check_to_new_group(check, name:)
    pick_new_group(check)
    fill_in("New group name", with: name)
    click_on("Save changes")
  end

  def float_check(check)
    visit(edit_check_path(check))
    page.check("Float with new items")
    click_on("Save changes")
  end

  def refresh_check(check)
    find_check(check).refresh_icon.click
    page
  end

  def expect_check_to_activate(check)
    yield

    expect { find_check(check).refresh_icon.click }
      .to activate_check(check.name).in(page)
  end

  it "allows editing a check" do
    check = create(:check, value: 5)
    sign_in(default_user)

    expect { update_check(check, Target: 5) }
      .to deactivate_check(check.name).in(page)
  end

  it "shows the current count" do
    check = create(:check, value: 12)
    sign_in(default_user)

    visit(edit_check_path(check))

    expect(page).to have_text("Current count: 12")
  end

  it "says when a check has not been counted yet" do
    check = create(:check)
    sign_in(default_user)

    visit(edit_check_path(check))

    expect(page).to have_text("Not counted yet")
  end

  it "allows moving a check to another group" do
    check = create(:check)
    create(:group, name: "notice")
    sign_in(default_user)

    move_check(check, to: "notice")

    expect(page).to have_flash(:success, "Check updated")
  end

  it "shows the group field when there is only one group" do
    check = create(:check)
    sign_in(default_user)

    visit(edit_check_path(check))

    expect(page).to have_select("Group", selected: check.group.name)
  end

  it "allows moving a check to a new group" do
    check, = create_list(:check, 2) # a second check so group headings show
    sign_in(default_user)

    move_check_to_new_group(check, name: "Side projects")

    expect(page).to have_flash(:success, "Check updated")
      .and have_text(/side projects/i)
  end

  it "shows an error when the new group name is taken" do
    check = create(:check)
    sign_in(default_user)

    move_check_to_new_group(check, name: check.group.name)

    expect(page).to have_text("New group name has already been taken")
      .and have_field("New group name", with: check.group.name)
  end

  it "hides the new group name field when a group is picked again" do
    check = create(:check)
    sign_in(default_user)

    pick_new_group(check)
    select(check.group.name, from: "Group")

    expect(page).to have_no_field("New group name")
  end

  it "allows deleting a check" do
    check = create(:check)
    sign_in(default_user)

    find_check(check).edit_icon.click
    accept_confirm { click_on("Delete check") }

    expect(page).to have_flash(:success, "Check deleted").and have_no_checks
  end

  it "allows setting a moving target on a check" do
    check = create(:check, value: 5)
    sign_in(default_user)

    Test::Check.next_values << 5 << 5
    update_check(check, Target: 5, Delta: 1, "Goal target": 4)

    expect_check_to_activate(check) { travel(1.day) }
  end

  it "allows letting the target float with new items" do
    check = create(:check, value: 5, target_value: 5)
    sign_in(default_user)

    float_check(check)
    Test::Check.next_values << 8

    expect(refresh_check(check)).to have_text("8 of 8")
  end

  it "allows setting how often a moving target drops" do
    check = create(:check, value: 5)
    sign_in(default_user)

    Test::Check.next_values << 5 << 5
    update_check(check, Target: 5, Delta: 1, "Delta interval (days)": 2)

    expect_check_to_activate(check) { travel(2.days) }
  end
end
