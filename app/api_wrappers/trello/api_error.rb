# frozen_string_literal: true

class Trello::ApiError < StandardError
  def self.for_status(status)
    error_class = status.not_found? ? Trello::NotFoundError : Trello::ApiError
    error_class.new("Trello API error #{status.code}")
  end
end
