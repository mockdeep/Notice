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
    around do |example|
      require Rails.root.join("spec/support/fake_api/github/client")
      existing_class = Integration::Github.client_class
      Integration::Github.client_class = FakeApi::Github::Client

      example.run

      Integration::Github.client_class = existing_class
    end

    # Takes [type, repo] pairs, such as [:issues, "a/b"].
    def group_with(*checks)
      build(:group, checks: checks.map { repo_check(*it) })
    end

    def repo_check(type, repo)
      build(:"github_repo_#{type}_check", repo:)
    end

    # Each missing check as [check class, repo].
    def missing_in(group)
      group.missing_repo_checks.map { [it.check_class, it.repo] }
    end

    it "lists the repo check types each repo doesn't have yet" do
      group = group_with([:issues, "a/b"], [:pull_requests, "a/b"])

      expect(missing_in(group))
        .to eq([[Check::Github::RepoHasDependabotAlerts, "a/b"]])
    end

    it "sorts by repo name" do
      group = group_with([:issues, "z/z"], [:issues, "a/a"])

      expect(missing_in(group).map(&:last).uniq).to eq(["a/a", "z/z"])
    end

    it "is empty when repos have every check type" do
      group = group_with(
        [:issues, "a/b"], [:pull_requests, "a/b"], [:dependabot_alerts, "a/b"]
      )

      expect(group.missing_repo_checks).to eq([])
    end

    it "treats repo names that differ only in case as the same repo" do
      group = group_with([:issues, "a/b"], [:pull_requests, "A/B"])

      expect(missing_in(group))
        .to eq([[Check::Github::RepoHasDependabotAlerts, "a/b"]])
    end

    it "suggests RuboCop todos for a repo with the todo file" do
      group = group_with([:issues, "rails/rails"])

      expect(missing_in(group))
        .to include([Check::Github::RepoHasRubocopTodos, "rails/rails"])
    end

    it "leaves out RuboCop todos for a repo without the todo file" do
      group = group_with([:issues, "a/b"])

      expect(missing_in(group).map(&:first))
        .not_to include(Check::Github::RepoHasRubocopTodos)
    end

    it "marks todo file checks unchecked when GitHub gives an error" do
      group = group_with([:issues, "rails/file-errors"])

      unchecked = group.missing_repo_checks.select(&:unchecked?)
      todo_checks = Check::Github::RepoCheck.check_classes
        .select { it < Check::Github::TodoFileCheck }
      expect(unchecked.map(&:check_class)).to eq(todo_checks)
    end

    it "ignores checks that aren't repo checks" do
      group = build(:group, checks: [build(:check)])

      expect(group.missing_repo_checks).to eq([])
    end
  end
end
