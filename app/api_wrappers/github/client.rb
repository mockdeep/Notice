# frozen_string_literal: true

class Github::Client
  WEB_ENDPOINT = "https://github.com"
  API_ENDPOINT = "https://api.github.com"
  # GitHub answers 403 with these messages when we can't read a repo's
  # Dependabot alerts.
  DEPENDABOT_ERRORS = {
    "Resource not accessible by integration" => Github::AppNotInstalledError,
    "Dependabot alerts are disabled" => Github::AlertsDisabledError,
  }.freeze

  attr_accessor :access_token

  def self.client_id
    Rails.configuration.x.github.client_id
  end

  def self.client_secret
    Rails.configuration.x.github.client_secret
  end

  def self.app_slug
    Rails.configuration.x.github.app_slug
  end

  def self.web_endpoint
    WEB_ENDPOINT
  end

  # Where people install the GitHub App on their account or org, or pick
  # which repos it can see.
  def self.install_url
    "#{WEB_ENDPOINT}/apps/#{app_slug}/installations/new"
  end

  def self.authorize_url(state:)
    params = { client_id:, state: }
    "#{WEB_ENDPOINT}/login/oauth/authorize?#{params.to_query}"
  end

  # Returns a hash with :access_token, :refresh_token and :expires_in.
  def self.exchange_code(code:)
    request_tokens(code:)
  end

  # GitHub hands back a new refresh token each time, and the old one stops
  # working.
  def self.refresh_tokens(refresh_token:)
    request_tokens(grant_type: "refresh_token", refresh_token:)
  end

  def initialize(access_token:)
    self.access_token = access_token
  end

  def count_assigned_pull_requests
    count_search_results("is:pr is:open assignee:@me")
  end

  def count_open_pull_requests(repo:)
    count_repo_search_results(repo, "is:pr is:open")
  end

  # Uses search rather than the repo's `open_issues_count`, which also
  # counts pull requests.
  def count_open_issues(repo:)
    count_repo_search_results(repo, "is:issue is:open")
  end

  # The list API has no total, so this fetches the alerts, 100 at a time.
  def count_open_dependabot_alerts(repo:)
    params = { state: "open", per_page: 100 }.to_query
    url = "#{API_ENDPOINT}/repos/#{repo}/dependabot/alerts?#{params}"
    Github::Request.get_all_pages(url, headers: api_headers).size
  rescue Github::ForbiddenError => e
    raise_for_dependabot_error(e)
  end

  def repo_exists?(repo:)
    url = "#{API_ENDPOINT}/repos/#{repo}"
    Github::Request.get_json(url, headers: api_headers)
    true
  rescue Github::NotFoundError
    false
  end

  def self.request_tokens(**form)
    url = "#{WEB_ENDPOINT}/login/oauth/access_token"
    form = { client_id:, client_secret:, **form }
    data = Github::Request.post_json(url, form:)
    raise_for_token_error(data[:error]) if data[:error]

    data.slice(:access_token, :refresh_token, :expires_in)
  end
  private_class_method :request_tokens

  # GitHub answers token errors with a 200 and an `error` field.
  def self.raise_for_token_error(error)
    error_class =
      if error == "bad_refresh_token" then Github::UnauthorizedError
      else Github::ApiError
      end
    raise error_class, "GitHub token request failed: #{error}"
  end
  private_class_method :raise_for_token_error

  private

  # Other 403s, like rate limits, are left as they are.
  def raise_for_dependabot_error(error)
    _, error_class =
      DEPENDABOT_ERRORS.find { |text, _| error.message.include?(text) }
    raise error if error_class.nil?

    raise error_class, error.message
  end

  # Search answers 422 when a repo in the query doesn't exist (or we can't
  # see it), rather than 404.
  def count_repo_search_results(repo, query)
    count_search_results("repo:#{repo} #{query}")
  rescue Github::UnprocessableError
    raise Github::NotFoundError, "GitHub repo #{repo} not found"
  end

  def count_search_results(query)
    params = { q: query, per_page: 1 }
    url = "#{API_ENDPOINT}/search/issues"
    data = Github::Request.get_json(url, headers: api_headers, params:)

    data[:total_count]
  end

  def api_headers
    {
      accept: "application/vnd.github+json",
      authorization: "Bearer #{access_token}",
      "X-GitHub-Api-Version": "2022-11-28",
    }
  end
end
