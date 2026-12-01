# frozen_string_literal: true

class Trello::ApiError < StandardError
  def self.for_status(status)
    error_class =
      if status.not_found? then Trello::NotFoundError
      elsif status.unauthorized? then Trello::UnauthorizedError
      else Trello::ApiError
      end
    error_class.new("Trello API error #{status.code}")
  end
end
