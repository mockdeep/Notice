# frozen_string_literal: true

require "rails_helper"

RSpec.describe Check::Github::RepoHasDependabotAlerts do
  around do |example|
    require Rails.root.join("spec/support/fake_api/github/client")
    existing_class = Integration::Github.client_class
    Integration::Github.client_class = FakeApi::Github::Client

    example.run

    Integration::Github.client_class = existing_class
  end

  def build_check(**)
    described_class.new(integration: create(:github_integration), **)
  end

  def create_check
    create(:github_repo_dependabot_alerts_check)
  end

  def repo_errors(repo)
    check = build_check(repo:)
    check.validate
    check.errors[:repo]
  end

  it_behaves_like "a GitHub repo check", lookup: :count_open_dependabot_alerts

  describe "validation" do
    it "adds an error when the app isn't installed on the repo" do
      expect(repo_errors("rails/no-app")).to eq(
        ["can't be read until the Notice GitHub App is installed on it"],
      )
    end

    it "adds an error when GitHub says Dependabot alerts are disabled" do
      expect(repo_errors("rails/no-alerts")).to eq(
        ["has Dependabot alerts turned off, or you don't have access to them"],
      )
    end

    it "does not look the repo up again for the same repo" do
      check = build_check(repo: "rails/rails")
      expect(check.integration)
        .to receive(:count_open_dependabot_alerts).once.and_return(0)

      2.times { check.next_step }
    end
  end

  describe "#next_count" do
    it "returns the count of open Dependabot alerts" do
      expect(build_check(repo: "rails/rails").next_count).to eq(4)
    end
  end

  describe "#default_name" do
    it "names the repo's Dependabot alerts" do
      check = build_check(repo: "rails/rails")

      expect(check.default_name).to eq("rails/rails Dependabot alerts")
    end
  end

  describe "#url" do
    it "links to the repo's Dependabot alerts" do
      check = build_check(repo: "rails/rails")

      expect(check.url).to eq("/github/rails/rails/security/dependabot")
    end
  end
end
