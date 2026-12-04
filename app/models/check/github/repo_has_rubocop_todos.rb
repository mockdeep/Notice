# frozen_string_literal: true

# Counts the offenses listed in a repo's `.rubocop_todo.yml`. The file
# must be there, even when empty, so a missing file is an error.
class Check::Github::RepoHasRubocopTodos < Check
  include Check::Github::RepoCheck

  TODO_PATH = ".rubocop_todo.yml"
  OFFENSE_COUNT = /^# Offense count: (\d+)$/

  # Only repos that have the file. Nil when GitHub gave an error.
  def self.suggest_for?(repo:, integration:)
    integration.file_exists?(repo:, path: TODO_PATH)
  end

  def default_name
    "#{repo} RuboCop todos"
  end

  def next_count
    contents = integration.file_contents(repo:, path: TODO_PATH)
    contents.scan(OFFENSE_COUNT).sum { |(count)| Integer(count, 10) }
  end

  def url
    "#{integration.web_endpoint}/#{repo}/blob/HEAD/#{TODO_PATH}"
  end

  private

  # Reading the file also shows whether the repo exists. GitHub answers
  # 404 for both, so only ask about the repo when the file isn't found.
  def look_up_repo
    next_count
    nil
  rescue ::Github::AppNotInstalledError
    :app_not_installed
  rescue ::Github::NotFoundError
    integration.repo_exists?(repo:) ? :no_rubocop_todo : :not_found
  end
end
