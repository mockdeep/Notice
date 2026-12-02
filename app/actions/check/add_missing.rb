# frozen_string_literal: true

# Adds a repo check that a group is missing, with its default name. The
# target starts at the current count so the check starts quiet, then drops
# by one a day and floats up with new items. Returns the check, with errors
# when it couldn't be saved.
class Check::AddMissing
  include JunkDrawer::Callable

  TARGET_ATTRIBUTES = { delta: 1, floats: true, goal_value: 0 }.freeze

  def call(group:, repo:, check_class:)
    check = build_check(group:, repo:, check_class:)
    return check unless check.save

    Check::Refresh.call(check)
    check.target.update!(value: check.last_value) if check.last_value
    check
  end

  private

  def build_check(group:, repo:, check_class:)
    user = group.user
    check = check_class.new(
      user:,
      group:,
      integration: user.integrations.github.first!,
      repo:,
      target_attributes: TARGET_ATTRIBUTES,
    )
    check.name = check.default_name
    check
  end
end
