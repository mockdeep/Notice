# frozen_string_literal: true

class FakeApi::Trello::Client
  attr_accessor :member_token

  def self.authorize_url(return_url:, **_args)
    "/trello/tokens/new?returnUrl=#{return_url}"
  end

  def initialize(member_token:)
    self.member_token = member_token
  end

  def find(entity, id)
    case entity
    when :member
      FakeApi::Trello::Implementation::Member.new
    when :board
      FakeApi::Trello::Implementation::Board.find(id)
    when :list
      FakeApi::Trello::Implementation::List.find(id)
    else
      raise ArgumentError, "unknown entity \"#{entity}\""
    end
  end

  def fetch_board(id:)
    board = find(:board, id)

    Trello::Board.new(id: board.id, name: board.name, url: board.url)
  end

  def fetch_lists(**)
    lists = FakeApi::Trello::Implementation::List.all

    lists.map { |list| Trello::List.new(id: list.id, name: list.name) }
  end

  def fetch_cards(**)
    [
      fake_card("card1", "Test Card 1", checklists: [fake_checklist]),
      fake_card("card2", "Test Card 2"),
    ]
  end

  def fetch_card(id:)
    card = fetch_cards.find { |c| c.id == id }
    card || (raise Trello::NotFoundError, "Trello API error 404")
  end

  def fake_card(id, name, checklists: [])
    short_url = "https://trello.com/c/#{id}"
    Trello::Card.new(id:, name:, short_url:, checklists:)
  end

  def fake_checklist
    Trello::Checklist.new(
      id: "checklist1",
      name: "Todo",
      check_items: [
        { id: "item1", name: "Write code", state: "incomplete", pos: 1 },
        { id: "item2", name: "Write tests", state: "incomplete", pos: 2 },
        { id: "item3", name: "Plan", state: "complete", pos: 0 },
      ],
    )
  end

  def update_checklist_item(**); end

  # A "revoked" token acts like one the user took back in Trello.
  def username
    if member_token == "revoked"
      raise Trello::UnauthorizedError, "Trello API error 401"
    end

    FakeApi::Trello::Implementation::Member.new.username
  end

  def fetch_boards
    FakeApi::Trello::Implementation::Board.all
  end

  def get(url); end
end
