# frozen_string_literal: true

# Shared setup for checks that count the offenses in a repo's lint todo
# file, like `.rubocop_todo.yml`. The files list each offense group under
# an `Offense count: N` comment. Including classes set `TODO_PATH`.
#
# The file must be there, even when empty, so a missing file is an error.
module Check::Github::TodoFileCheck
  extend ActiveSupport::Concern
  include Check::Github::RepoCheck

  OFFENSE_COUNT = %r{^\s*(?:#|//) Offense count: (\d+)$}

  class_methods do
    # Only repos that have the file. Nil when GitHub gave an error.
    def suggest_for?(repo:, integration:)
      integration.file_exists?(repo:, path: self::TODO_PATH)
    end
  end

  def next_count
    contents = integration.file_contents(repo:, path: todo_path)
    contents.scan(OFFENSE_COUNT).sum { |(count)| Integer(count, 10) }
  end

  def url
    "#{integration.web_endpoint}/#{repo}/blob/HEAD/#{todo_path}"
  end

  private

  def todo_path
    self.class::TODO_PATH
  end

  # Reading the file also shows whether the repo exists. GitHub answers
  # 404 for both, so only ask about the repo when the file isn't found.
  def look_up_repo
    next_count
    nil
  rescue ::Github::AppNotInstalledError
    :app_not_installed
  rescue ::Github::NotFoundError
    integration.repo_exists?(repo:) ? :no_todo_file : :not_found
  end

  def repo_error_details
    { path: todo_path }
  end
end
