# frozen_string_literal: true

class Check::Github::RepoHasRubocopTodos < Check
  include Check::Github::TodoFileCheck

  TODO_PATH = ".rubocop_todo.yml"

  def default_name
    "#{repo} RuboCop todos"
  end
end
