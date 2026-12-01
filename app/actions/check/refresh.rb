# frozen_string_literal: true

class Check::Refresh
  include JunkDrawer::Callable

  # Only errors the user can fix, by removing or replacing the check.
  # Others, like network blips, are left to fail quietly and retry.
  NOT_FOUND_ERRORS = [Trello::NotFoundError, Github::NotFoundError].freeze

  def call(check)
    # Every call would fail until the user reconnects.
    return if check.integration.needs_reconnect?

    unless check.manual?
      count = check.counts.create!(value: check.next_count)
      check.update!(latest_count: count, refresh_error: nil)
    end
    Target::Refresh.call(check.target)
  rescue *NOT_FOUND_ERRORS
    save_not_found(check)
  rescue Trello::UnauthorizedError
    unauthorized(check)
  end

  private

  def unauthorized(check)
    integration = check.integration
    if integration.token_valid?
      save_not_found(check)
    else
      integration.update!(needs_reconnect: true)
    end
  end

  def save_not_found(check)
    message = I18n.t("checks.refresh.not_found", service: check.service)
    check.update!(refresh_error: message)
  end
end
