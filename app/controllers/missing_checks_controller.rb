# frozen_string_literal: true

class MissingChecksController < ApplicationController
  def index
    render(Views::MissingChecks::Index.new(groups:))
  end

  def create
    check = Check::AddMissing.call(group:, repo:, check_class:)

    if check.persisted?
      flash[:success] = t(".success", name: check.name)
      redirect_to(missing_checks_path)
    else
      view = Views::MissingChecks::Index.new(groups:, failed_checks: [check])
      render(view, status: :unprocessable_content)
    end
  end

  private

  def groups
    current_user.groups.preload(:checks).order(:name)
  end

  def group
    current_user.groups.find(params.expect(:group_id))
  end

  def repo
    params.expect(:repo)
  end

  def check_class
    Check::Github::RepoCheck.check_class_for(params.expect(:check_type)) ||
      (raise ActionController::BadRequest)
  end
end
