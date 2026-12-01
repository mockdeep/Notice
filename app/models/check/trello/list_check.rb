# frozen_string_literal: true

# Shared setup for checks that start by picking a Trello board and list.
module Check::Trello::ListCheck
  extend ActiveSupport::Concern

  included do
    store_accessor :data, :board_id, :list_id
    validates :board_id, :list_id, presence: true
    delegate :fetch_boards, to: :integration
  end

  def service
    "Trello"
  end

  def icon
    ["fab", "trello"]
  end

  def next_step
    self.class::STEPS.find { |step| public_send(step).blank? }
  end

  def board
    integration.fetch_board(id: board_id)
  end

  def lists
    integration.fetch_lists(board_id:)
  end

  def cards
    integration.fetch_cards(list_id:)
  end
end
