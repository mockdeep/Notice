# frozen_string_literal: true

class Integration::Github < Integration
  # Renew a little early so a token doesn't run out partway through a call.
  RENEW_MARGIN = 5.minutes

  validates :access_token, presence: true
  store_accessor :data, :access_token, :refresh_token, :access_token_expires_at
  delegate(
    :count_assigned_pull_requests,
    :count_open_dependabot_alerts,
    :count_open_issues,
    :count_open_pull_requests,
    :file_contents,
    :repo_exists?,
    to: :client,
  )

  class << self
    attr_writer :client_class
  end

  def self.client_class
    @client_class ||= ::Github::Client
  end

  def self.authorize_url(state:)
    client_class.authorize_url(state:)
  end

  def service
    "GitHub"
  end

  # Called after a 401. GitHub only answers 401 for a bad token, never for
  # a single repo, so there's nothing to double-check.
  def login_broken?
    true
  end

  def web_endpoint
    self.class.client_class.web_endpoint
  end

  def install_url
    self.class.client_class.install_url
  end

  # Kept per repo and path, so a page that asks about the same file more
  # than once only calls GitHub once. Nil when GitHub gives an error.
  def file_exists?(repo:, path:)
    @files_exist ||= {}
    key = [repo.downcase, path]
    return @files_exist[key] if @files_exist.key?(key)

    @files_exist[key] = file_found?(repo:, path:)
  end

  def code=(code)
    store_tokens(self.class.client_class.exchange_code(code:))
  end

  private

  def file_found?(repo:, path:)
    file_contents(repo:, path:)
    true
  rescue ::Github::NotFoundError
    false
  rescue ::Github::ApiError
    nil
  end

  def client
    renew_access_token if access_token_expiring?
    self.class.client_class.new(access_token:)
  end

  def access_token_expiring?
    return false if access_token_expires_at.blank?

    Time.zone.parse(access_token_expires_at) < RENEW_MARGIN.from_now
  end

  # Each refresh token works only once. Without the lock, two jobs could
  # both use it, and the one GitHub refuses would wrongly flag a reconnect.
  def renew_access_token
    with_lock do
      next unless access_token_expiring?

      tokens = self.class.client_class.refresh_tokens(refresh_token:)
      store_tokens(tokens)
      save!
    end
  end

  # Leaves no expiry time if GitHub sends none, so the token is kept.
  def store_tokens(tokens)
    self.access_token = tokens[:access_token]
    self.refresh_token = tokens[:refresh_token]
    expires_in = tokens[:expires_in]
    self.access_token_expires_at =
      (expires_in.seconds.from_now.iso8601 if expires_in)
  end
end
