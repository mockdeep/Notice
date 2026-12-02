# frozen_string_literal: true

require "rails_helper"

RSpec.describe MissingChecksController do
  around do |example|
    require Rails.root.join("spec/support/fake_api/github/client")
    existing_class = Integration::Github.client_class
    Integration::Github.client_class = FakeApi::Github::Client

    example.run

    Integration::Github.client_class = existing_class
  end

  describe "#index" do
    it "shows each group and repo with missing checks" do
      check = create(:github_repo_issues_check, repo: "rails/rails")
      login_as(check.user)

      get(missing_checks_path)

      expect(rendered).to have_text(check.group.name)
        .and have_text("rails/rails")
    end

    it "lists only the check types a repo is missing" do
      login_as(create(:github_repo_issues_check).user)

      get(missing_checks_path)

      expect(rendered).to have_text("Open PRs")
        .and have_text("Dependabot alerts").and have_no_text("Open issues")
    end

    it "says so when nothing is missing" do
      login_as(create(:user))

      get(missing_checks_path)

      expect(rendered).to have_text("Nothing missing.")
    end

    it "does not list other users' groups" do
      create(:github_repo_issues_check)
      login_as(create(:user))

      get(missing_checks_path)

      expect(rendered).to have_no_text("rails/rails")
    end
  end
end
