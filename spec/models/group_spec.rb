# frozen_string_literal: true

require "rails_helper"

RSpec.describe Group do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to have_many(:checks).dependent(:restrict_with_exception) }
  it { is_expected.to validate_presence_of(:user_id) }
  it { is_expected.to validate_presence_of(:name) }

  it "validates name is unique per user" do
    expect(build(:group)).to validate_uniqueness_of(:name).scoped_to(:user_id)
  end

  describe "#missing_repo_checks" do
    # Takes [type, repo] pairs, such as [:issues, "a/b"].
    def group_with(*checks)
      build(:group, checks: checks.map { repo_check(*it) })
    end

    def repo_check(type, repo)
      build(:"github_repo_#{type}_check", repo:)
    end

    def all_but(*check_classes)
      Check::Github::RepoCheck.check_classes - check_classes
    end

    it "lists the repo check types each repo doesn't have yet" do
      group = group_with([:issues, "a/b"])

      expected = all_but(Check::Github::RepoHasOpenIssues)
      expect(group.missing_repo_checks).to eq("a/b" => expected)
    end

    it "sorts the repos by name" do
      group = group_with([:issues, "z/z"], [:issues, "a/a"])

      expect(group.missing_repo_checks.keys).to eq(["a/a", "z/z"])
    end

    it "leaves out repos that have every check type" do
      group = group_with(
        [:issues, "a/b"], [:pull_requests, "a/b"], [:dependabot_alerts, "a/b"]
      )

      expect(group.missing_repo_checks).to eq({})
    end

    it "treats repo names that differ only in case as the same repo" do
      group = group_with([:issues, "a/b"], [:pull_requests, "A/B"])

      expected = [Check::Github::RepoHasDependabotAlerts]
      expect(group.missing_repo_checks).to eq("a/b" => expected)
    end

    it "ignores checks that aren't repo checks" do
      group = build(:group, checks: [build(:check)])

      expect(group.missing_repo_checks).to eq({})
    end
  end
end
