# frozen_string_literal: true

require "rails_helper"

RSpec.describe Check do
  it { is_expected.to belong_to(:integration) }
  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:group) }
  it { is_expected.to have_one(:target).dependent(:delete) }
  it { is_expected.to have_many(:counts).dependent(:delete_all) }
  it { is_expected.to validate_presence_of(:integration_id) }
  it { is_expected.to validate_presence_of(:user_id) }
  it { is_expected.to validate_presence_of(:group) }
  it { is_expected.to validate_presence_of(:target) }
  it { is_expected.to delegate_method(:value).to(:target).with_prefix }

  it "allows the same name in different groups" do
    create(:check, name: "Open PRs")
    other_group = create(:group)

    other_check = build(:check, name: "Open PRs", group: other_group)

    expect(other_check).to be_valid
  end

  it "does not allow a group that belongs to another user" do
    other_group = create(:group, user: create(:user))

    check = build(:check, group: other_group)
    check.validate

    expect(check.errors[:group]).to include("must be one of your groups")
  end

  it "does not allow the same name in one group" do
    create(:check, name: "Open PRs")

    expect(build(:check, name: "Open PRs")).not_to be_valid
  end

  describe "#new_group_name" do
    it "creates the group when the check saves" do
      check = build(:check, group_id: "", new_group_name: "Side projects")
      check.save!

      expect(default_user.groups.pluck(:name)).to include("Side projects")
    end

    it "is ignored when an existing group is picked" do
      group = create(:group)
      check = build(:check, group_id: group.id, new_group_name: "Unused")

      expect { check.save! }.not_to change(Group, :count)
    end

    it "does not allow a name the user already has" do
      create(:group, name: "Side projects")
      check = build(:check, group_id: "", new_group_name: "Side projects")
      check.validate

      expect(check.errors.full_messages)
        .to include("New group name has already been taken")
    end

    it "does not allow a blank name" do
      check = build(:check, group_id: "", new_group_name: " ")
      check.validate

      expect(check.errors.full_messages)
        .to include("New group name can't be blank")
    end
  end

  describe ".last_counted_before" do
    it "returns checks with counts prior to timestamp" do
      count = create(:count, created_at: 1.day.ago)
      check = count.check

      expect(described_class.last_counted_before(1.minute.ago)).to eq([check])
    end

    it "does not return checks with counts after the timestamp" do
      check = create(:check)
      create(:count, check:, created_at: 5.minutes.ago)
      create(:count, check:, created_at: 3.days.ago)

      expect(described_class.last_counted_before(1.hour.ago)).to eq([])
    end

    it "returns checks with no counts" do
      check = create(:check)

      expect(described_class.last_counted_before(Time.zone.now)).to eq([check])
    end
  end

  describe "#manual?" do
    it "returns false" do
      expect(described_class.new.manual?).to be(false)
    end
  end

  describe "#active?" do
    it "returns true when latest count > 0" do
      check = create(:check, value: 1)

      expect(check.active?).to be(true)
    end

    it "returns false when latest count == 0" do
      check = create(:check, value: 0)

      expect(check.active?).to be(false)
    end

    it "returns false when no latest count exist" do
      check = create(:check)

      expect(check.active?).to be(false)
    end

    it "returns false when latest count < target value" do
      check = create(:check, value: 1, target_value: 2)

      expect(check.active?).to be(false)
    end

    it "returns false when latest count == target value" do
      check = create(:check, value: 1, target_value: 1)

      expect(check.active?).to be(false)
    end

    it "returns true when latest count > target value" do
      check = create(:check, value: 2, target_value: 1)

      expect(check.active?).to be(true)
    end
  end

  describe ".up_next" do
    it "maps checks becoming active this week to their dates, soonest first" do
      later = create(:check, value: 5, target_value: 8, target_delta: 1)
      create(:check, value: 5, target_value: 20, target_delta: 1)
      soon = create(:check, value: 5, target_value: 5, target_delta: 1)

      expect(up_next.to_a)
        .to eq([[soon, Time.zone.today + 1], [later, Time.zone.today + 4]])
    end

    it "sorts checks becoming active on the same day by name" do
      options = { value: 5, target_value: 5, target_delta: 1 }
      zebra = create(:check, name: "zebra", **options)
      apple = create(:check, name: "Apple", **options)

      expect(up_next.keys).to eq([apple, zebra])
    end

    def up_next
      described_class.up_next(described_class.all)
    end
  end

  describe "#next_active_date" do
    it "returns the first day the target drops below the latest count" do
      check = create(:check, value: 5, target_value: 8, target_delta: 1)

      expect(check.next_active_date).to eq(Time.zone.today + 4)
    end

    it "returns nil when that's more than 6 days away" do
      check = create(:check, value: 5, target_value: 12, target_delta: 1)

      expect(check.next_active_date).to be_nil
    end

    it "returns nil when the target isn't dropping" do
      check = create(:check, value: 5, target_value: 5, target_delta: 0)

      expect(check.next_active_date).to be_nil
    end

    it "returns nil when the check hasn't been counted" do
      check = create(:check, target_value: 5, target_delta: 1)

      expect(check.next_active_date).to be_nil
    end
  end

  describe "#refresh=" do
    it "calls #refresh when given the string 'true'" do
      check = create(:check)

      expect { check.refresh = "true" }
        .to invoke(:call).on(Check::Refresh).with(check)
    end

    it "calls #refresh when given true" do
      check = create(:check)

      expect { check.refresh = true }
        .to invoke(:call).on(Check::Refresh).with(check)
    end

    it "does not call #refresh when given false" do
      check = create(:check)

      expect { check.refresh = false }.not_to invoke(:call).on(Check::Refresh)
    end

    it "does not call #refresh when given something truthy" do
      check = create(:check)

      expect { check.refresh = "troof" }.not_to invoke(:call).on(Check::Refresh)
    end
  end

  describe "#next_count" do
    it "raises a NotImplementedError" do
      expect { described_class.new.next_count }
        .to raise_error(NotImplementedError)
    end
  end
end
