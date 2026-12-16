# frozen_string_literal: true

class Check < ApplicationRecord
  belongs_to :user
  belongs_to :integration
  belongs_to :group
  belongs_to :latest_count, class_name: "Count"
  has_one :target, dependent: :delete
  has_many :counts, dependent: :delete_all

  validates :name, presence: true, uniqueness: { scope: :group_id }
  validates :integration_id, :group, :user_id, :target, presence: true
  validate :group_belongs_to_user
  validate :new_group_valid

  accepts_nested_attributes_for :target, update_only: true

  # Set by the "New group" choice in the group dropdown, which sends a blank
  # group_id. The group is created when the check saves.
  attribute :new_group_name, :string

  before_validation :build_new_group

  scope(
    :last_counted_before,
    lambda { |timestamp|
      left_joins(:counts)
          .having(
            "MAX(counts.created_at) < ? OR COUNT(counts) = 0",
            timestamp,
          )
          .group("checks.id")
    },
  )

  # Lowest to highest.
  PRIORITIES = [:normal, :high, :urgent].freeze

  delegate :value, to: :target, prefix: true

  def self.top_priority(checks)
    checks.select(&:active?).map(&:priority).max_by { PRIORITIES.index(it) }
  end

  # The checks that will become active in the next week, each mapped to the
  # day it will. Soonest first, then by name within each day.
  def self.up_next(checks)
    checks.index_with(&:next_active_date).compact
      .sort_by { |check, date| [date, check.name.downcase] }.to_h
  end

  def self.model_name
    ActiveModel::Name.new(base_class)
  end

  def manual?
    false
  end

  # Suggested name to pre-fill when creating a check. Nil when there's
  # nothing to go on.
  def default_name
    nil
  end

  def active?
    last_value.present? && last_value > target.value
  end

  # The first day in the next week when the target will drop below the
  # latest count, if the count stays the same. Nil when that won't happen.
  # The week ends the day before today's weekday comes round again, so
  # each day in it has its own name.
  def next_active_date
    return if last_value.nil?

    today = Time.zone.today
    (today..(today + 6)).find { last_value > target.value_on(it) }
  end

  # Every check is normal priority until checks get a priority setting.
  def priority
    :normal
  end

  def refresh=(refresh)
    Check::Refresh.call(self) if ["true", true].include?(refresh)
  end

  def next_count
    raise NotImplementedError, "next_count should be implemented on sub-classes"
  end

  def last_value
    latest_count && latest_count.value
  end

  # Makes the given count the latest one, floating the target with it.
  def update_latest_count!(count, **attributes)
    target.float(from: last_value, to: count.value)
    update!(latest_count: count, **attributes)
  end

  private

  def group_belongs_to_user
    return if group.nil? || group.user_id == user_id

    errors.add(:group, "must be one of your groups")
  end

  def build_new_group
    return if group_id.present? || new_group_name.nil?

    self.group = Group.new(user:, name: new_group_name.strip)
  end

  def new_group_valid
    return unless group&.new_record? && group.invalid?

    group.errors.each { errors.add(:new_group_name, it.message) }
  end
end
