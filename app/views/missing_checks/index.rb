# frozen_string_literal: true

class Views::MissingChecks::Index < Views::Base
  # Failed checks are ones that couldn't be added. Their rows show why.
  def initialize(groups:, failed_checks: [])
    super()
    @failed_checks = failed_checks
    missing_by_group = groups.index_with(&:missing_repo_checks)
    @missing_by_group = missing_by_group.reject { |_, missing| missing.empty? }
  end

  def view_template
    PageHeader(title: translate(:title), subtitle: translate(:subtitle))

    if @missing_by_group.empty?
      all_clear
    else
      @missing_by_group.each { |group, missing| group_section(group, missing) }
    end
  end

  private

  def group_section(group, missing)
    section(class: "missing-checks-group") do
      group_heading(group)
      ul(class: "missing-check-rows") do
        missing.each { missing_check_row(group, it) }
      end
    end
  end

  def missing_check_row(group, missing)
    repo = missing.repo
    check_class = missing.check_class
    type_name = translate(check_class.type_key, :types)

    li(class: "missing-check-row") do
      span(class: "missing-check-row-repo") { repo }
      span(class: "missing-check-row-type") { type_name }
      row_action(group, missing, type_name)
    end
  end

  # Rows GitHub couldn't be checked for can't be added, so they only say
  # why.
  def row_action(group, missing, type_name)
    repo = missing.repo
    check_class = missing.check_class
    return row_error(translate(:unchecked)) if missing.unchecked?

    add_button(group, repo, check_class, type_name)
    row_errors(group, repo, check_class)
  end

  def add_button(group, repo, check_class, type_name)
    button_to(
      translate(:add),
      missing_checks_path,
      params: { group_id: group.id, repo:, check_type: check_class.type_key },
      class: "btn btn-small",
      aria: { label: translate(:add_label, type: type_name, repo:) },
    )
  end

  def group_heading(group)
    div(class: "missing-checks-group-heading") do
      h2 { group.name }
      add_all_button(group)
    end
  end

  def add_all_button(group)
    button_to(
      translate(:add_all),
      group_missing_checks_path(group),
      class: "btn btn-small",
      aria: { label: translate(:add_all_label, group: group.name) },
    )
  end

  def row_errors(group, repo, check_class)
    failed_check = find_failed_check(group, repo, check_class)
    return unless failed_check

    row_error(failed_check.errors.full_messages.to_sentence)
  end

  def row_error(message)
    span(class: "missing-check-row-error check-error") do
      Icon("fas", "triangle-exclamation", aria: { hidden: true })
      plain(message)
    end
  end

  def find_failed_check(group, repo, check_class)
    @failed_checks.find do |check|
      check.is_a?(check_class) &&
        check.group_id == group.id &&
        check.repo.casecmp?(repo)
    end
  end

  def all_clear
    div(class: "all-clear") do
      p(class: "all-clear-title") { translate(:all_clear_title) }
      p { translate(:all_clear) }
    end
  end

  def translate(key, *nested, **)
    I18n.t(key, scope: [:views, :missing_checks, :index, *nested], **)
  end
end
