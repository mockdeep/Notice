# frozen_string_literal: true

require "rails_helper"

RSpec.describe Github::Client do
  delegate :client_id, :client_secret, to: :described_class

  def token_url
    "https://github.com/login/oauth/access_token"
  end

  def search_url
    query = { q: "is:pr is:open assignee:@me", per_page: 1 }.to_query
    "https://api.github.com/search/issues?#{query}"
  end

  def client
    described_class.new(access_token: "blah")
  end

  describe ".authorize_url" do
    it "returns a URL to authorize GitHub access" do
      result = described_class.authorize_url(state: "abc")

      params = { client_id:, state: "abc" }.to_query
      expected = "https://github.com/login/oauth/authorize?#{params}"
      expect(result).to eq(expected)
    end
  end

  def token_body
    { access_token: "tok", refresh_token: "ref", expires_in: 28_800 }
  end

  describe ".exchange_code" do
    it "returns the tokens" do
      stub_request(:post, token_url)
        .with(body: { client_id:, client_secret:, code: "c1" })
        .to_return(body: token_body.merge(scope: "").to_json)

      expect(described_class.exchange_code(code: "c1")).to eq(token_body)
    end

    it "raises Github::ApiError when GitHub returns an error" do
      stub_request(:post, token_url)
        .to_return(body: { error: "bad_verification_code" }.to_json)

      expect { described_class.exchange_code(code: "c1") }
        .to raise_error(Github::ApiError, /bad_verification_code/)
    end
  end

  describe ".refresh_tokens" do
    def refresh_form
      { client_id:, client_secret:, grant_type: "refresh_token" }
    end

    it "returns new tokens" do
      stub_request(:post, token_url)
        .with(body: { **refresh_form, refresh_token: "old" })
        .to_return(body: token_body.to_json)

      result = described_class.refresh_tokens(refresh_token: "old")
      expect(result).to eq(token_body)
    end

    it "raises Github::UnauthorizedError when the refresh token is bad" do
      stub_request(:post, token_url)
        .to_return(body: { error: "bad_refresh_token" }.to_json)

      expect { described_class.refresh_tokens(refresh_token: "old") }
        .to raise_error(Github::UnauthorizedError, /bad_refresh_token/)
    end

    it "raises Github::ApiError on other errors" do
      stub_request(:post, token_url)
        .to_return(body: { error: "incorrect_client_credentials" }.to_json)

      expect { described_class.refresh_tokens(refresh_token: "old") }
        .to raise_error(Github::ApiError, /incorrect_client_credentials/)
    end
  end

  describe "#count_assigned_pull_requests" do
    it "returns the total count from the search API" do
      stub_request(:get, search_url)
        .with(headers: { "Authorization" => "Bearer blah" })
        .to_return(body: { total_count: 42, items: [] }.to_json)

      expect(client.count_assigned_pull_requests).to eq(42)
    end

    it "raises Github::ApiError on non-2xx response" do
      stub_request(:get, search_url)
        .to_return(status: 401, body: "Unauthorized")

      expect { client.count_assigned_pull_requests }
        .to raise_error(Github::ApiError)
    end

    it "raises Github::ApiError on network failure" do
      stub_request(:get, search_url).to_raise(HTTP::ConnectionError)

      expect { client.count_assigned_pull_requests }
        .to raise_error(Github::ApiError)
    end

    it "does not treat a 422 as not found, since there's no repo" do
      stub_request(:get, search_url).to_return(status: 422, body: "{}")

      expect { client.count_assigned_pull_requests }
        .to raise_error(Github::UnprocessableError)
    end
  end

  describe "#count_open_pull_requests" do
    it "returns the total count of open pull requests in the repo" do
      query = { q: "repo:rails/rails is:pr is:open", per_page: 1 }.to_query
      stub_request(:get, "https://api.github.com/search/issues?#{query}")
        .to_return(body: { total_count: 7, items: [] }.to_json)

      expect(client.count_open_pull_requests(repo: "rails/rails")).to eq(7)
    end

    it "raises Github::NotFoundError when GitHub can't search the repo" do
      query = { q: "repo:rails/gone is:pr is:open", per_page: 1 }.to_query
      stub_request(:get, "https://api.github.com/search/issues?#{query}")
        .to_return(status: 422, body: "{}")

      expect { client.count_open_pull_requests(repo: "rails/gone") }
        .to raise_error(Github::NotFoundError)
    end
  end

  describe "#count_open_issues" do
    it "returns the total count of open issues in the repo" do
      query = { q: "repo:rails/rails is:issue is:open", per_page: 1 }.to_query
      stub_request(:get, "https://api.github.com/search/issues?#{query}")
        .to_return(body: { total_count: 9, items: [] }.to_json)

      expect(client.count_open_issues(repo: "rails/rails")).to eq(9)
    end

    it "raises Github::NotFoundError when GitHub can't search the repo" do
      query = { q: "repo:rails/gone is:issue is:open", per_page: 1 }.to_query
      stub_request(:get, "https://api.github.com/search/issues?#{query}")
        .to_return(status: 422, body: "{}")

      expect { client.count_open_issues(repo: "rails/gone") }
        .to raise_error(Github::NotFoundError)
    end
  end

  describe ".install_url" do
    it "links to the app's install page" do
      slug = Rails.configuration.x.github.app_slug
      expected = "https://github.com/apps/#{slug}/installations/new"

      expect(described_class.install_url).to eq(expected)
    end
  end

  describe "#count_open_dependabot_alerts" do
    def alerts_url(**params)
      query = { state: "open", per_page: 100, **params }.to_query
      "https://api.github.com/repos/rails/rails/dependabot/alerts?#{query}"
    end

    def count
      client.count_open_dependabot_alerts(repo: "rails/rails")
    end

    def stub_forbidden(message)
      stub_request(:get, alerts_url)
        .to_return(status: 403, body: { message: }.to_json)
    end

    it "counts the open alerts" do
      stub_request(:get, alerts_url)
        .with(headers: { "Authorization" => "Bearer blah" })
        .to_return(body: [{}, {}].to_json)

      expect(count).to eq(2)
    end

    it "follows the next page link" do
      next_link = %(<#{alerts_url(after: "x")}>; rel="next")
      stub_request(:get, alerts_url)
        .to_return(body: [{}, {}].to_json, headers: { "Link" => next_link })
      stub_request(:get, alerts_url(after: "x")).to_return(body: [{}].to_json)

      expect(count).to eq(3)
    end

    it "raises Github::AppNotInstalledError when the app can't see it" do
      stub_forbidden("Resource not accessible by integration")

      expect { count }.to raise_error(Github::AppNotInstalledError)
    end

    it "raises Github::AlertsDisabledError when alerts are turned off" do
      stub_forbidden("Dependabot alerts are disabled for this repository.")

      expect { count }.to raise_error(Github::AlertsDisabledError)
    end

    it "raises Github::ForbiddenError for other 403s" do
      stub_forbidden("API rate limit exceeded")

      expect { count }.to raise_error(Github::ForbiddenError)
    end

    it "raises Github::NotFoundError when the repo is missing" do
      stub_request(:get, alerts_url).to_return(status: 404, body: "{}")

      expect { count }.to raise_error(Github::NotFoundError)
    end
  end

  describe "#file_contents" do
    def file_url
      "https://api.github.com/repos/rails/rails/contents/.rubocop_todo.yml"
    end

    def contents
      client.file_contents(repo: "rails/rails", path: ".rubocop_todo.yml")
    end

    def stub_forbidden(message)
      stub_request(:get, file_url)
        .to_return(status: 403, body: { message: }.to_json)
    end

    def raw_headers
      {
        "Accept" => "application/vnd.github.raw+json",
        "Authorization" => "Bearer blah",
      }
    end

    it "returns the raw file" do
      stub_request(:get, file_url)
        .with(headers: raw_headers)
        .to_return(body: "# Offense count: 2\n")

      expect(contents).to eq("# Offense count: 2\n")
    end

    it "raises Github::NotFoundError when the file is missing" do
      stub_request(:get, file_url).to_return(status: 404, body: "{}")

      expect { contents }.to raise_error(Github::NotFoundError)
    end

    it "raises Github::AppNotInstalledError when the app can't read it" do
      stub_forbidden("Resource not accessible by integration")

      expect { contents }.to raise_error(Github::AppNotInstalledError)
    end

    it "raises Github::ForbiddenError for other 403s" do
      stub_forbidden("API rate limit exceeded")

      expect { contents }.to raise_error(Github::ForbiddenError)
    end
  end

  describe "#repo_exists?" do
    def repo_url
      "https://api.github.com/repos/rails/rails"
    end

    it "returns true when GitHub finds the repo" do
      stub_request(:get, repo_url)
        .with(headers: { "Authorization" => "Bearer blah" })
        .to_return(body: { full_name: "rails/rails" }.to_json)

      expect(client.repo_exists?(repo: "rails/rails")).to be(true)
    end

    it "returns false when GitHub returns 404" do
      stub_request(:get, repo_url).to_return(status: 404, body: "{}")

      expect(client.repo_exists?(repo: "rails/rails")).to be(false)
    end

    it "raises Github::UnauthorizedError when the token is rejected" do
      stub_request(:get, repo_url).to_return(status: 401, body: "{}")

      expect { client.repo_exists?(repo: "rails/rails") }
        .to raise_error(Github::UnauthorizedError)
    end

    it "raises Github::ApiError on other errors" do
      stub_request(:get, repo_url).to_return(status: 500, body: "")

      expect { client.repo_exists?(repo: "rails/rails") }
        .to raise_error(Github::ApiError)
    end
  end
end
