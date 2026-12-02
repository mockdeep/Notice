# frozen_string_literal: true

class Views::MissingChecks::Index < Views::Base
  def initialize(groups:)
    super()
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
          check_classes.each { missing_check_row(repo, it) }
        end
      end
    end
  end

  def missing_check_row(repo, check_class)
    li(class: "missing-check-row") do
      span(class: "missing-check-row-repo") { repo }
      span(class: "missing-check-row-type") { type_name(check_class) }
    end
  end

  def type_name(check_class)
    translate(check_class.name.demodulize.underscore, :types)
  end

  def all_clear
    div(class: "all-clear") do
      p(class: "all-clear-title") { translate(:all_clear_title) }
      p { translate(:all_clear) }
    end
  end

  def translate(key, *nested)
    I18n.t(key, scope: [:views, :missing_checks, :index, *nested])
  end
end
