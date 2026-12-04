# frozen_string_literal: true

require_relative "../modules"

class FakeApi::Github::Client
  attr_accessor :access_token

  KNOWN_REPOS = ["rails/rails"].freeze
  # A repo that exists but has none of the files checks look for.
  REPO_WITHOUT_FILES = "rails/no-files"
  # A repo whose files are all empty.
  REPO_WITH_EMPTY_FILES = "rails/empty-files"
  # A repo GitHub gives an error for when asked for files.
  REPO_WITH_FILE_ERRORS = "rails/file-errors"
  RUBOCOP_TODO = <<~YAML
    # Old note: # Offense count: 9
    # Offense count: 2
    Style/Documentation:
      Enabled: false

    # Offense count: 3
    Metrics/MethodLength:
      Max: 20
  YAML
  ESLINT_TODO = <<~TS
    const config: Linter.Config[] = [
      // Old note: // Offense count: 9
      // Offense count: 4
      {
        files: ["app/javascript/application.ts"],
        rules: { "@stylistic/semi": "off" },
      },
      // Offense count: 7
      {
        files: ["spec/javascript/setup.ts"],
        rules: { "@stylistic/max-len": "off" },
      },
    ];
  TS
  STYLELINT_TODO = <<~YAML
    overrides:

      # Old note: # Offense count: 9
      # Offense count: 6
      - rules: { 'selector-class-pattern': null }
        files:
        - app/assets/stylesheets/application.css

      # Offense count: 2
      - rules: { 'color-named': null }
        files:
        - app/assets/stylesheets/application.css
  YAML
  # Files in the known repos.
  FILES = {
    ".rubocop_todo.yml" => RUBOCOP_TODO,
    ".eslint_todo.ts" => ESLINT_TODO,
    ".stylelint_todo.yml" => STYLELINT_TODO,
  }.freeze
  # Repos where Dependabot alerts can't be read, and why.
  ALERT_ERRORS = {
    "rails/no-app" => Github::AppNotInstalledError,
    "rails/no-alerts" => Github::AlertsDisabledError,
  }.freeze

  def self.web_endpoint
    "/github"
  end

  def self.install_url
    "#{web_endpoint}/apps/notice/installations/new"
  end

  def self.authorize_url(state:)
    "#{web_endpoint}/login/oauth/authorize?state=#{state}"
  end

  def self.exchange_code(**)
    {
      access_token: "some-auth-token",
      refresh_token: "some-refresh-token",
      expires_in: 8.hours.to_i,
    }
  end

  def self.refresh_tokens(**)
    {
      access_token: "new-auth-token",
      refresh_token: "new-refresh-token",
      expires_in: 8.hours.to_i,
    }
  end

  def initialize(access_token:)
    self.access_token = access_token
  end

  def count_assigned_pull_requests
    2
  end

  def count_open_issues(repo:)
    KNOWN_REPOS.include?(repo) ? 5 : 0
  end

  def count_open_dependabot_alerts(repo:)
    error_class = ALERT_ERRORS[repo]
    raise error_class, "can't read alerts for #{repo}" if error_class
    return 4 if KNOWN_REPOS.include?(repo)

    raise Github::NotFoundError, "#{repo} not found"
  end

  def count_open_pull_requests(repo:)
    KNOWN_REPOS.include?(repo) ? 3 : 0
  end

  def file_contents(repo:, path:)
    if repo == "rails/no-app"
      raise Github::AppNotInstalledError, "can't read files in #{repo}"
    end
    return "" if repo == REPO_WITH_EMPTY_FILES
    raise Github::ApiError, "GitHub is down" if repo == REPO_WITH_FILE_ERRORS
    return FILES[path] if KNOWN_REPOS.include?(repo) && FILES.key?(path)

    raise Github::NotFoundError, "#{repo}/#{path} not found"
  end

  def repo_exists?(repo:)
    KNOWN_REPOS.include?(repo) ||
      [REPO_WITHOUT_FILES, REPO_WITH_EMPTY_FILES, REPO_WITH_FILE_ERRORS]
        .include?(repo)
  end
end
