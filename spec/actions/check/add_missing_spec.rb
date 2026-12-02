# frozen_string_literal: true

require "rails_helper"

RSpec.describe Check::AddMissing do
  around do |example|
    require Rails.root.join("spec/support/fake_api/github/client")
    existing_class = Integration::Github.client_class
    Integration::Github.client_class = FakeApi::Github::Client

    example.run

    Integration::Github.client_class = existing_class
  end

  def add(repo: "rails/rails", check_class: Check::Github::RepoHasOpenIssues)
    integration = Integration::Github.first || create(:github_integration)
    group = integration.user.groups.first
    described_class.call(group:, repo:, check_class:)
  end

  it "adds the check with its default name" do
    check = add

    expect(check).to be_persisted
      .and have_attributes(name: "rails/rails issues")
  end

  it "records the current count" do
    expect(add.last_value).to eq(5)
  end

  it "starts the target at the current count, dropping and floating" do
    target = add.target.reload

    expect(target)
      .to have_attributes(value: 5, delta: 1, floats: true, goal_value: 0)
  end

  it "returns the check with errors when GitHub can't read the repo" do
    check = add(
      repo: "rails/no-app",
      check_class: Check::Github::RepoHasDependabotAlerts,
    )

    expect(check.errors[:repo]).to include(/Notice GitHub App is installed/)
  end

  it "returns the check with errors when the name is taken" do
    create(:github_repo_issues_check, name: "rails/rails issues")

    check = add

    expect(check.errors[:name]).to include("has already been taken")
  end
end
