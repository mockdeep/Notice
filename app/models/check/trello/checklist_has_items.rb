# frozen_string_literal: true

class Check::Trello::ChecklistHasItems < Check
  include Check::Trello::ListCheck

  store_accessor :data, :card_id, :checklist_id
  validates :card_id, :checklist_id, presence: true
  delegate :url, :checklists, to: :card

  STEPS = ["board_id", "list_id", "card_id", "checklist_id", "name"].freeze

  def default_name
    checklist && "#{card.name}: #{checklist.name}"
  end

  def next_count
    unless checklist
      raise ::Trello::ApiError, "Checklist #{checklist_id} not found"
    end

    checklist.incomplete_items.count
  end

  # Fetched by id, not through the list, so the check keeps working
  # when the card moves to another list.
  def card
    @card ||= integration.fetch_card(id: card_id)
  end

  def cards_with_checklists
    cards.select { |card| card.checklists.any? }
  end

  private

  def checklist
    checklists.find { it.id == checklist_id }
  end
end
