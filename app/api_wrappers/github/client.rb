# frozen_string_literal: true

class Github::Client
  WEB_ENDPOINT = "https://github.com"
  API_ENDPOINT = "https://api.github.com"

  attr_accessor :access_token

  def self.client_id
    Rails.configuration.x.github.client_id
  end

  def self.client_secret
    Rails.configuration.x.github.client_secret
  end

  def self.web_endpoint
    WEB_ENDPOINT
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

  def self.request_json(method, url, headers: {}, **)
    response = HTTP.timeout(connect: 5, read: 10)
      .headers(accept: "application/json", **headers)
      .public_send(method, url, **)
    raise_for_status(response.status)

    JSON.parse(response.body, symbolize_names: true)
  rescue HTTP::Error, JSON::ParserError => e
    raise Github::ApiError, "GitHub request failed: #{e.message}"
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

  def repo_exists?(repo:)
    self.class.request_json(
      :get,
      "#{API_ENDPOINT}/repos/#{repo}",
      headers: api_headers,
    )
    true
  rescue Github::NotFoundError
    false
  end

  def self.raise_for_status(status)
    return if status.success?

    error_class =
      if status.not_found? then Github::NotFoundError
      elsif status.unauthorized? then Github::UnauthorizedError
      elsif status.code == 422 then Github::UnprocessableError
      else Github::ApiError
      end
    raise error_class, "GitHub API error #{status.code}"
  end
  private_class_method :raise_for_status

  def self.request_tokens(**form)
    url = "#{WEB_ENDPOINT}/login/oauth/access_token"
    form = { client_id:, client_secret:, **form }
    data = request_json(:post, url, form:)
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
    data = self.class.request_json(:get, url, headers: api_headers, params:)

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
