# frozen_string_literal: true

class Check::Trello::ListHasCards < Check
  include Check::Trello::ListCheck

  delegate :url, to: :board

  STEPS = ["board_id", "list_id", "name"].freeze

  def default_name
    lists.find { it.id == list_id }&.name
  end

  def next_count
    cards.count
  end

  def update_checklist_item(card_id:, item_id:, state:)
    integration.update_checklist_item(card_id:, item_id:, state:)
  end
end
