# frozen_string_literal: true

class Group < ApplicationRecord
  belongs_to :user
  has_many :checks, dependent: :restrict_with_exception

  validates :user_id, presence: true
  validates :name, presence: true, uniqueness: { scope: :user_id }

  # The GitHub repo check types this group doesn't have yet for each of its
  # repos, as a list of Group::MissingRepoCheck sorted by repo. A group's
  # repos are the ones its repo checks already count. Types that don't fit
  # a repo are left out.
  def missing_repo_checks
    repo_checks = checks.grep(Check::Github::RepoCheck)
    by_repo = repo_checks.group_by { it.repo.downcase }.sort.map(&:last)

    by_repo.flat_map { missing_for_repo(it) }
  end

  private

  # Some types ask GitHub whether they fit, so they're only asked once the
  # repo is known to lack them.
  def missing_for_repo(same_repo)
    repo = same_repo.first.repo
    integration = same_repo.first.integration
    check_classes = Check::Github::RepoCheck.check_classes
    (check_classes - same_repo.map(&:class)).filter_map do |check_class|
      suggest = check_class.suggest_for?(repo:, integration:)
      next if suggest == false

      Group::MissingRepoCheck.new(repo:, check_class:, unchecked: suggest.nil?)
    end
  end
end
