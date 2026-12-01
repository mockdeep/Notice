# frozen_string_literal: true

class TrelloCheckTypesController < ApplicationController
  def index
    render(Views::TrelloCheckTypes::Index.new(integration:))
  end

  private

  def integration
    current_user.integrations.trello.find(params.expect(:trello_integration_id))
  end
end
