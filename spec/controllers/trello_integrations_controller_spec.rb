# frozen_string_literal: true

require "rails_helper"

RSpec.describe TrelloIntegrationsController do
  describe "#new" do
    it "redirects to the check types page when integration already exists" do
      integration = create(:trello_integration)
      login_as(integration.user)

      get(:new)

      expected_path = trello_integration_check_types_path(integration)
      expect(response).to redirect_to(expected_path)
    end

    it "renders the new page when integration does not exist" do
      login_as(create(:user))

      get(:new)

      expect(rendered).to have_link("Connect to Trello")
    end

    it "renders the new page when integration needs a reconnect" do
      integration = create(:trello_integration, needs_reconnect: true)
      login_as(integration.user)

      get(:new)

      expect(rendered).to have_link("Connect to Trello")
    end
  end

  describe "#create" do
    include ActiveJob::TestHelper

    def reconnect
      integration = create(:trello_integration, needs_reconnect: true)
      login_as(integration.user)
      get(:create, params: { token: "new-token" })
      integration.reload
    end

    it "creates an integration and goes to the check types page" do
      login_as(create(:user))

      get(:create, params: { token: "a-token" })

      integration = Integration::Trello.sole
      path = trello_integration_check_types_path(integration)
      expect(response).to redirect_to(path)
    end

    it "updates the token when reconnecting" do
      expect(reconnect.member_token).to eq("new-token")
    end

    it "clears the reconnect flag when reconnecting" do
      expect(reconnect.needs_reconnect).to be(false)
    end

    it "refreshes the integration's checks when reconnecting" do
      integration = create(:trello_integration, needs_reconnect: true)
      check = create(:check, integration:)
      login_as(integration.user)

      expect { get(:create, params: { token: "new-token" }) }
        .to have_enqueued_job(CallableJob).with("Check::Refresh", check)
    end

    it "goes to the checks page when reconnecting" do
      reconnect

      expect(response).to redirect_to(checks_path)
    end
  end
end
