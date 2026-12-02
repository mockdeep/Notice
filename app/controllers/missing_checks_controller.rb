# frozen_string_literal: true

class MissingChecksController < ApplicationController
  def index
    groups = current_user.groups.preload(:checks).order(:name)

    render(Views::MissingChecks::Index.new(groups:))
  end
end
