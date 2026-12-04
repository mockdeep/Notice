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

    it "lists RuboCop todos for a repo with the todo file" do
      login_as(create(:github_repo_issues_check, repo: "rails/rails").user)

      get(missing_checks_path)

      expect(rendered).to have_text("RuboCop todos")
    end

    it "leaves out RuboCop todos for a repo without the todo file" do
      login_as(create(:github_repo_issues_check, repo: "rails/no-files").user)

      get(missing_checks_path)

      expect(rendered).to have_no_text("RuboCop todos")
    end

    it "says when it couldn't check GitHub for a row" do
      repo = "rails/file-errors"
      login_as(create(:github_repo_issues_check, repo:).user)

      get(missing_checks_path)

      error = /RuboCop todos.*Couldn't check GitHub/
      expect(rendered).to have_css(".missing-check-row", text: error)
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

  describe "#create" do
    def post_create(check, check_type: "repo_has_open_pull_requests")
      login_as(check.user)
      params = { group_id: check.group.id, repo: "rails/rails", check_type: }

      post(missing_checks_path, params:)
    end

    it "adds the check" do
      check = create(:github_repo_issues_check)

      expect { post_create(check) }.to change(check.group.checks, :count).by(1)
    end

    it "goes back to the missing checks page" do
      post_create(create(:github_repo_issues_check))

      expect(response).to redirect_to(missing_checks_path)
    end

    it "says which check it added" do
      post_create(create(:github_repo_issues_check))

      expect(flash[:success]).to eq("Added rails/rails pull requests")
    end

    it "shows why on the row when the check can't be added" do
      name = "rails/rails pull requests"
      post_create(create(:github_repo_issues_check, name:))

      error = /Open PRs.*Name has already been taken/
      expect(rendered).to have_css(".missing-check-row", text: error)
    end

    it "rejects an unknown check type" do
      post_create(create(:github_repo_issues_check), check_type: "nope")

      expect(response).to have_http_status(:bad_request)
    end

    it "does not add checks to another user's group" do
      group = create(:group, user: create(:user))
      login_as(create(:github_integration).user)

      post(missing_checks_path, params: { group_id: group.id })

      expect(response).to have_http_status(:not_found)
    end
  end
end
