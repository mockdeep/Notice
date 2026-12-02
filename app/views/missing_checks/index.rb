# frozen_string_literal: true

class Views::MissingChecks::Index < Views::Base
  # A failed check is one that couldn't be added. Its row shows why.
  def initialize(groups:, failed_check: nil)
    super()
    @failed_check = failed_check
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
      h2(class: "missing-checks-group-heading") { group.name }
      ul(class: "missing-check-rows") do
        missing.each do |repo, check_classes|
          check_classes.each { missing_check_row(group, repo, it) }
        end
      end
    end
  end

  def missing_check_row(group, repo, check_class)
    type_name = translate(check_class.type_key, :types)

    li(class: "missing-check-row") do
      span(class: "missing-check-row-repo") { repo }
      span(class: "missing-check-row-type") { type_name }
      add_button(group, repo, check_class, type_name)
      row_errors(group, repo, check_class)
    end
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

  def row_errors(group, repo, check_class)
    return unless failed?(group, repo, check_class)

    span(class: "missing-check-row-error check-error") do
      Icon("fas", "triangle-exclamation", aria: { hidden: true })
      plain(@failed_check.errors.full_messages.to_sentence)
    end
  end

  def failed?(group, repo, check_class)
    @failed_check.is_a?(check_class) &&
      @failed_check.group_id == group.id &&
      @failed_check.repo.casecmp?(repo)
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
