# frozen_string_literal: true

require "rails_helper"

RSpec.describe Target do
  it { is_expected.to belong_to(:check) }

  it { is_expected.to validate_presence_of(:check) }
  it { is_expected.to validate_presence_of(:value) }
  it { is_expected.to validate_presence_of(:delta) }
  it { is_expected.to validate_presence_of(:goal_value) }
  it { is_expected.to validate_presence_of(:next_refresh_at) }

  it do
    is_expected.to validate_numericality_of(:delta_interval_days)
      .only_integer.is_greater_than(0)
  end

  it { is_expected.to delegate_method(:user).to(:check) }
  it { is_expected.to delegate_method(:name).to(:check).with_prefix(true) }

  it do
    create(:check)

    expect(described_class.new).to validate_uniqueness_of(:check_id)
  end

  describe "rescheduling the next refresh" do
    it "resets next_refresh_at when delta_interval_days changes" do
      target = create(:target)

      expect { target.update!(delta_interval_days: 3) }
        .to change_record(target, :next_refresh_at)
        .to(3.days.from_now.to_date)
    end

    it "does not change next_refresh_at when other fields change" do
      target = create(:target, next_refresh_at: 5.days.from_now.to_date)

      expect { target.update!(value: 3) }
        .to not_change_record(target, :next_refresh_at)
    end
  end

  describe ".unreached_goal" do
    it "returns targets where goal_value != value" do
      target1 = create(:target, value: 5, goal_value: 0)
      target2 = create(:target, value: 0, goal_value: 5)
      expected_targets = [target1, target2]

      expect(described_class.unreached_goal).to match_array(expected_targets)
    end

    it "does not return targets where goal_value == value" do
      create(:target, value: 5, goal_value: 5)
      create(:target, value: 0, goal_value: 0)

      expect(described_class.unreached_goal).to be_empty
    end
  end
end
