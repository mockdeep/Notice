# frozen_string_literal: true

require "rails_helper"

RSpec.describe Target do
  describe "#goal_reached?" do
    it "returns true when the target matches its goal target" do
      expect(described_class.new(value: 3, goal_value: 3)).to be_goal_reached
    end

    it "returns false when the target hasn't reached its goal target" do
      expect(described_class.new(value: 5, goal_value: 3))
        .not_to be_goal_reached
    end
  end

  describe "#value_on" do
    def build_target(**attributes)
      described_class.new(
        value: 10,
        delta: 2,
        delta_interval_days: 3,
        goal_value: 0,
        next_refresh_at: Time.zone.today + 2,
        **attributes,
      )
    end

    it "returns the current value before the next drop" do
      target = build_target

      expect(target.value_on(Time.zone.today + 1)).to eq(10)
    end

    it "drops once on the day of the next drop" do
      target = build_target

      expect(target.value_on(Time.zone.today + 2)).to eq(8)
    end

    it "doesn't drop again until the interval has passed" do
      target = build_target

      expect(target.value_on(Time.zone.today + 4)).to eq(8)
    end

    it "drops again after each interval" do
      target = build_target

      expect(target.value_on(Time.zone.today + 5)).to eq(6)
    end

    it "doesn't drop below the goal target" do
      target = build_target(goal_value: 7)

      expect(target.value_on(Time.zone.today + 5)).to eq(7)
    end

    it "treats an overdue drop as happening today" do
      target = build_target(next_refresh_at: 2.days.ago)

      expect(target.value_on(Time.zone.today)).to eq(8)
    end

    it "counts intervals from today when a drop is overdue" do
      target = build_target(next_refresh_at: 2.days.ago)

      expect(target.value_on(Time.zone.today + 3)).to eq(6)
    end
  end
end
