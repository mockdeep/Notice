# frozen_string_literal: true

require "rails_helper"

RSpec.describe Check::Trello::ChecklistHasItems do
  around do |example|
    existing_class = Integration::Trello.client_class
    Integration::Trello.client_class = FakeApi::Trello::Client

    example.run

    Integration::Trello.client_class = existing_class
  end

  def build_check(card_id: "card1", checklist_id: "checklist1")
    integration = create(:trello_integration)
    described_class.new(integration:, card_id:, checklist_id:)
  end

  describe "#next_count" do
    it "returns the count of incomplete items" do
      expect(build_check.next_count).to eq(2)
    end

    it "raises when the checklist is not on the card" do
      check = build_check(checklist_id: "nope")

      expect { check.next_count }.to raise_error(Trello::NotFoundError)
    end

    it "raises when the card is not found" do
      check = build_check(card_id: "nope")

      expect { check.next_count }.to raise_error(Trello::NotFoundError)
    end
  end

  describe "#default_name" do
    it "returns the card and checklist names" do
      expect(build_check.default_name).to eq("Test Card 1: Todo")
    end

    it "returns nil when the checklist isn't found" do
      expect(build_check(checklist_id: "nope").default_name).to be_nil
    end
  end

  describe "#url" do
    it "returns the card's url" do
      expect(build_check.url).to eq("https://trello.com/c/card1")
    end

    it "does not call Trello" do
      check = build_check(card_id: "nope")

      expect(check.url).to eq("https://trello.com/c/nope")
    end
  end

  describe "#cards_with_checklists" do
    it "leaves out cards without a checklist" do
      check = build_check
      check.list_id = "inbox"

      expect(check.cards_with_checklists.map(&:id)).to eq(["card1"])
    end
  end

  describe "#next_step" do
    it "returns the first step without a value" do
      check = described_class.new(board_id: "b", list_id: "l", card_id: "")

      expect(check.next_step).to eq("card_id")
    end
  end
end
