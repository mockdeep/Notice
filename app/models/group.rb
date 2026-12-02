# frozen_string_literal: true

class Group < ApplicationRecord
  belongs_to :user
  has_many :checks, dependent: :restrict_with_exception

  validates :user_id, presence: true
  validates :name, presence: true, uniqueness: { scope: :user_id }

  # The GitHub repo check types this group doesn't have yet for each of its
  # repos, as a hash of repo to check classes, sorted by repo. A group's
  # repos are the ones its repo checks already count. Repos with nothing
  # missing are left out.
  def missing_repo_checks
    repo_checks = checks.grep(Check::Github::RepoCheck)
    by_repo = repo_checks.group_by { it.repo.downcase }.sort.map(&:last)

    missing =
      by_repo.to_h do |same_repo|
        check_classes = Check::Github::RepoCheck.check_classes
        [same_repo.first.repo, check_classes - same_repo.map(&:class)]
      end
    missing.reject { |_, check_classes| check_classes.empty? }
  end
end
