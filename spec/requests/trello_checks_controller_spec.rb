# frozen_string_literal: true

require "rails_helper"

RSpec.describe TrelloChecksController do
  around do |example|
    existing_class = Integration::Trello.client_class
    Integration::Trello.client_class = FakeApi::Trello::Client

    example.run

    Integration::Trello.client_class = existing_class
  end

  def integration
    @integration ||= create(:trello_integration).tap { login_as(it.user) }
  end

  def picks
    { board_id: "dev-board", list_id: "inbox" }
  end

  def get_new(check_type: "checklist_items", **check)
    params = { check_type: }
    params[:check] = check if check.any?
    get(new_trello_integration_check_path(integration), params:)
  end

  describe "#new" do
    it "shows the card step after the list for a checklist check" do
      get_new(**picks)

      expect(response.body).to include("Pick a card")
    end

    it "offers cards that have a checklist" do
      get_new(**picks)

      expect(response.body).to include("Test Card 1")
    end

    it "leaves out cards without a checklist" do
      get_new(**picks)

      expect(response.body).not_to include("Test Card 2")
    end

    it "shows the checklist step after the card" do
      get_new(**picks, card_id: "card1")

      expect(response.body).to include("Pick a checklist")
    end

    it "carries earlier picks to the name step" do
      get_new(**picks, card_id: "card1", checklist_id: "checklist1")

      expect(response.body).to include(%(value="card1"))
    end

    it "shows the name step after the list for a list check" do
      get_new(check_type: "list_cards", **picks)

      expect(response.body).to include("Name your check")
    end

    it "responds with bad request for an unknown check type" do
      get_new(check_type: "nope")

      expect(response).to have_http_status(:bad_request)
    end
  end

  describe "#create" do
    def create_params
      check = { **picks, card_id: "card1", checklist_id: "checklist1" }
      { check_type: "checklist_items", check: { **check, name: "Todo" } }
    end

    it "creates a checklist check with its count" do
      post(trello_integration_checks_path(integration), params: create_params)

      created = Check::Trello::ChecklistHasItems.sole
      expect(created.last_value).to eq(2)
    end
  end
end
