# frozen_string_literal: true

require "rails_helper"

RSpec.describe TrelloCheckTypesController do
  describe "#index" do
    ["list_cards", "checklist_items"].each do |check_type|
      it "links to the new #{check_type} check page" do
        integration = create(:trello_integration)
        login_as(integration.user)

        get(trello_integration_check_types_path(integration))

        path = new_trello_integration_check_path(integration, check_type:)
        expect(response.body).to include(%(href="#{path}"))
      end
    end

    it "does not show another user's integration" do
      integration = create(:trello_integration)
      login_as(create(:user))

      get(trello_integration_check_types_path(integration))

      expect(response).to have_http_status(:not_found)
    end
  end
end
