# frozen_string_literal: true

class Check::Github::RepoHasEslintTodos < Check
  include Check::Github::TodoFileCheck

  TODO_PATH = ".eslint_todo.ts"

  def default_name
    "#{repo} ESLint todos"
  end
end
