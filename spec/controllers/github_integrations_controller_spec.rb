# frozen_string_literal: true

require "rails_helper"

RSpec.describe GithubIntegrationsController do
  describe "#new" do
    it "redirects to the check types page when integration already exists" do
      integration = create(:github_integration)
      login_as(integration.user)

      get(:new)

      expected_path = github_integration_check_types_path(integration)
      expect(response).to redirect_to(expected_path)
    end

    it "renders the new page when integration does not exist" do
      login_as(create(:user))

      get(:new)

      expect(rendered).to have_link("Connect to GitHub")
    end

    it "renders the new page when integration needs a reconnect" do
      integration = create(:github_integration, needs_reconnect: true)
      login_as(integration.user)

      get(:new)

      expect(rendered).to have_link("Connect to GitHub")
    end
  end

  describe "#create" do
    include ActiveJob::TestHelper

    around do |example|
      existing_class = Integration::Github.client_class
      Integration::Github.client_class = FakeApi::Github::Client

      example.run

      Integration::Github.client_class = existing_class
    end

    def sign_in_again(integration)
      login_as(integration.user)
      session[:github_state] = "abc"
      get(:create, params: { state: "abc", code: "a-code" })
    end

    def reconnect
      integration = create(:github_integration, needs_reconnect: true)
      sign_in_again(integration)
      integration.reload
    end

    it "updates the token when reconnecting" do
      expect(reconnect.access_token).to eq("some-auth-token")
    end

    it "clears the reconnect flag when reconnecting" do
      expect(reconnect.needs_reconnect).to be(false)
    end

    it "refreshes the integration's checks when reconnecting" do
      integration = create(:github_integration, needs_reconnect: true)
      check = create(:check, integration:)

      expect { sign_in_again(integration) }
        .to have_enqueued_job(CallableJob).with("Check::Refresh", check)
    end

    it "goes to the checks page when reconnecting" do
      reconnect

      expect(response).to redirect_to(checks_path)
    end

    it "raises an error when :state parameter does not match" do
      session[:user_id] = create(:user).id
      session[:github_state] = "baa"

      expect { get(:create, params: { state: "boo" }) }
        .to raise_error(ActionController::RoutingError, "Not Found")
    end
  end
end
