# frozen_string_literal: true

class Views::GithubCheckTypes::Index < Views::Base
  CHECK_TYPES = [
    { key: :assigned_pull_requests, icon: ["fas", "user"] },
    { key: :repo_pull_requests, icon: ["fas", "code-pull-request"] },
    { key: :repo_issues, icon: ["fas", "circle-dot"] },
    { key: :repo_dependabot_alerts, icon: ["fas", "shield-halved"] },
    { key: :repo_rubocop_todos, icon: ["fas", "list-check"] },
    { key: :repo_eslint_todos, icon: ["fab", "js"] },
    { key: :repo_stylelint_todos, icon: ["fab", "css3-alt"] },
  ].freeze

  def initialize(integration:)
    super()
    @integration = integration
  end

  def view_template
    PageHeader(title: translate(:title), subtitle: translate(:subtitle))

    div(class: "source-options") do
      CHECK_TYPES.each { |check_type| check_type_option(**check_type) }
    end
  end

  private

  def check_type_option(key:, icon:)
    path = new_github_integration_check_path(@integration, check_type: key)

    link_to(path, class: "source-option") do
      span(class: "source-option-icon") { Icon(*icon, aria: { hidden: true }) }
      span(class: "source-option-name") { translate(:name, key) }
      span(class: "source-option-about") { translate(:about, key) }
    end
  end

  def translate(key, *nested)
    I18n.t(key, scope: [:views, :github_check_types, :index, *nested])
  end
end
