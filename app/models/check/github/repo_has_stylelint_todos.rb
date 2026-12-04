# frozen_string_literal: true

class Check::Github::RepoHasStylelintTodos < Check
  include Check::Github::TodoFileCheck

  TODO_PATH = ".stylelint_todo.yml"

  def default_name
    "#{repo} Stylelint todos"
  end
end
