# frozen_string_literal: true

require "rails_helper"

RSpec.describe GroupMissingChecksController do
  around do |example|
    require Rails.root.join("spec/support/fake_api/github/client")
    existing_class = Integration::Github.client_class
    Integration::Github.client_class = FakeApi::Github::Client

    example.run

    Integration::Github.client_class = existing_class
  end

  def post_create(check)
    login_as(check.user)

    post(group_missing_checks_path(check.group))
  end

  describe "#create" do
    it "adds every check the group is missing" do
      check = create(:github_repo_issues_check)

      expect { post_create(check) }.to change(check.group.checks, :count).by(3)
    end

    it "goes back to the missing checks page" do
      post_create(create(:github_repo_issues_check))

      expect(response).to redirect_to(missing_checks_path)
    end

    it "says how many checks it added" do
      post_create(create(:github_repo_issues_check))

      expect(flash[:success]).to eq("Added 3 checks")
    end

    it "adds what it can when some checks can't be added" do
      name = "rails/rails pull requests"
      check = create(:github_repo_issues_check, name:)

      expect { post_create(check) }.to change(check.group.checks, :count).by(2)
    end

    it "shows why on the rows of checks it couldn't add" do
      name = "rails/rails pull requests"
      post_create(create(:github_repo_issues_check, name:))

      error = /Open PRs.*Name has already been taken/
      expect(rendered).to have_css(".missing-check-row", text: error)
    end

    it "skips checks it couldn't check GitHub for" do
      check = create(:github_repo_issues_check, repo: "rails/file-errors")

      expect { post_create(check) }
        .not_to change(Check::Github::RepoHasRubocopTodos, :count)
    end

    it "does not add checks to another user's group" do
      group = create(:group, user: create(:user))
      login_as(create(:github_integration).user)

      post(group_missing_checks_path(group))

      expect(response).to have_http_status(:not_found)
    end
  end
end
