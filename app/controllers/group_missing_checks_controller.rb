# frozen_string_literal: true

# Adds every repo check a group is missing, in one go. Adds what it can and
# shows why the rest couldn't be added.
class GroupMissingChecksController < ApplicationController
  def create
    checks = add_all
    added, failed = checks.partition(&:persisted?)
    message = t(".success", count: added.count)

    if failed.empty?
      flash[:success] = message
      redirect_to(missing_checks_path)
    else
      flash.now[:success] = message if added.any?
      render(failed_view(failed), status: :unprocessable_content)
    end
  end

  private

  def add_all
    group.missing_repo_checks.reject(&:unchecked?).map do |missing|
      Check::AddMissing.call(
        group:,
        repo: missing.repo,
        check_class: missing.check_class,
      )
    end
  end

  def failed_view(failed_checks)
    groups = current_user.groups.preload(checks: :integration).order(:name)
    Views::MissingChecks::Index.new(groups:, failed_checks:)
  end

  def group
    @group ||= current_user.groups.find(params.expect(:group_id))
  end
end
