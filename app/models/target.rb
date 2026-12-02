# frozen_string_literal: true

class Target < ApplicationRecord
  attribute :delta, :integer, default: 0
  attribute :delta_interval_days, :integer, default: 1
  attribute :goal_value, :integer, default: 0
  attribute :next_refresh_at, :datetime, default: -> { Time.zone.tomorrow }
  attribute :value, :integer, default: 0

  belongs_to :check

  delegate :user, to: :check
  delegate :name, to: :check, prefix: true

  validates :check_id, uniqueness: true
  validates :value,
            :check,
            :delta,
            :goal_value,
            :next_refresh_at,
            presence: true
  validates :delta_interval_days,
            numericality: { only_integer: true, greater_than: 0 }

  before_save :reschedule_refresh, if: :delta_interval_days_changed?

  scope :unreached_goal, -> { where("goal_value != value") }

  def goal_reached?
    value == goal_value
  end

  # When the target floats, raises it by however much the count went up,
  # but not above the new count, so any room below the target is used up
  # first. Never lowers the target.
  def float(from:, to:)
    return unless floats? && from && to > from

    raised = [value + to - from, to].min
    self.value = raised if raised > value
  end

  # The target's value on the given day, if it keeps dropping on schedule.
  # A drop that's overdue counts as happening today.
  def value_on(date)
    return value if date < next_drop_date

    drops = (Integer(date - next_drop_date) / delta_interval_days) + 1
    [goal_value, value - (drops * delta)].max
  end

  private

  def next_drop_date
    [next_refresh_at.to_date, Time.zone.today].max
  end

  def reschedule_refresh
    self.next_refresh_at = Time.zone.today + delta_interval_days
  end
end
