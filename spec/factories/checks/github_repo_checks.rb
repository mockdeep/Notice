# frozen_string_literal: true

FactoryBot.define do
  factory(
    :github_repo_pull_requests_check,
    class: "Check::Github::RepoHasOpenPullRequests",
    parent: :check,
  ) do
    integration { association(:github_integration) }
    repo { "rails/rails" }
  end

  factory(
    :github_repo_issues_check,
    class: "Check::Github::RepoHasOpenIssues",
    parent: :check,
  ) do
    integration { association(:github_integration) }
    repo { "rails/rails" }
  end

  factory(
    :github_repo_dependabot_alerts_check,
    class: "Check::Github::RepoHasDependabotAlerts",
    parent: :check,
  ) do
    integration { association(:github_integration) }
    repo { "rails/rails" }
  end

  factory(
    :github_repo_rubocop_todos_check,
    class: "Check::Github::RepoHasRubocopTodos",
    parent: :check,
  ) do
    integration { association(:github_integration) }
    repo { "rails/rails" }
  end

  factory(
    :github_repo_eslint_todos_check,
    class: "Check::Github::RepoHasEslintTodos",
    parent: :check,
  ) do
    integration { association(:github_integration) }
    repo { "rails/rails" }
  end

  factory(
    :github_repo_stylelint_todos_check,
    class: "Check::Github::RepoHasStylelintTodos",
    parent: :check,
  ) do
    integration { association(:github_integration) }
    repo { "rails/rails" }
  end
end
