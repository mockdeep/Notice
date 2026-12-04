# frozen_string_literal: true

# Shared setup for checks that count something in one GitHub repo.
module Check::Github::RepoCheck
  extend ActiveSupport::Concern

  REPO_FORMAT = %r{\A[\w.-]+/[\w.-]+\z}
  GITHUB_URL_PREFIX = %r{\A(https?://)?(www\.)?github\.com/}i

  STEPS = ["repo", "name"].freeze

  # Every check type that counts something in one repo. A method rather
  # than a constant, since the classes include this module.
  def self.check_classes
    [
      Check::Github::RepoHasOpenIssues,
      Check::Github::RepoHasOpenPullRequests,
      Check::Github::RepoHasDependabotAlerts,
      Check::Github::RepoHasRubocopTodos,
      Check::Github::RepoHasEslintTodos,
      Check::Github::RepoHasStylelintTodos,
    ]
  end

  # The check type the given key names, as `type_key` gives it. Nil when
  # no type has that key.
  def self.check_class_for(type_key)
    check_classes.find { it.type_key == type_key }
  end

  class_methods do
    # Names the check type in params and translations.
    def type_key
      name.demodulize.underscore
    end

    # Whether to suggest this type for the repo on the missing checks
    # page, or nil when GitHub gave an error. Types that only fit some
    # repos override this.
    # Takes `repo:` and `integration:`.
    def suggest_for?(**)
      true
    end
  end

  included do
    store_accessor :data, :repo
    # Only look the repo up when it's set, so refreshes don't call GitHub
    # twice or fail if the repo later goes away.
    validate :repo_must_exist, if: -> { new_record? || repo_changed? }

    # Defined here rather than in the module body so it sits above the
    # store accessor's `repo=` and can call it with `super`.
    #
    # Accepts "owner/name" or a GitHub URL such as
    # "https://github.com/owner/name/pulls".
    def repo=(value)
      super(normalize_repo(value))
    end
  end

  def service
    "GitHub"
  end

  def icon
    ["fab", "github"]
  end

  def next_step
    return "repo" if repo.nil? || !repo_ready?

    "name" if name.nil?
  end

  private

  def normalize_repo(value)
    return if value.nil?

    path = value.strip.sub(GITHUB_URL_PREFIX, "")
    path.split("/").first(2).join("/").delete_suffix(".git")
  end

  def repo_ready?
    errors.delete(:repo)
    repo_must_exist
    errors[:repo].empty?
  end

  def repo_must_exist
    if repo.blank?
      errors.add(:repo, :blank)
    elsif !repo.match?(REPO_FORMAT)
      errors.add(:repo, :invalid)
    elsif (error = repo_lookup_error)
      errors.add(:repo, error, **repo_error_details)
    end
  end

  # Kept per repo, so the steps and validation only ask GitHub once.
  def repo_lookup_error
    @repo_lookup_errors ||= {}
    return @repo_lookup_errors[repo] if @repo_lookup_errors.key?(repo)

    @repo_lookup_errors[repo] = look_up_repo
  end

  # Filled into repo error messages, such as a file's path.
  def repo_error_details
    {}
  end

  # Returns an error key, or nil when the repo is usable. Checks that need
  # more than the repo existing override this.
  def look_up_repo
    :not_found unless integration.repo_exists?(repo:)
  end
end
