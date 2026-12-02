# frozen_string_literal: true

class Check::Github::RepoHasDependabotAlerts < Check
  include Check::Github::RepoCheck

  def default_name
    "#{repo} Dependabot alerts"
  end

  def next_count
    integration.count_open_dependabot_alerts(repo:)
  end

  def url
    "#{integration.web_endpoint}/#{repo}/security/dependabot"
  end

  private

  # Reading the alerts also shows whether the repo exists, so one call
  # covers both.
  def look_up_repo
    next_count
    nil
  rescue ::Github::AppNotInstalledError
    :app_not_installed
  rescue ::Github::AlertsDisabledError
    :alerts_disabled
  rescue ::Github::NotFoundError
    :not_found
  end
end
