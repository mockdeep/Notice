# frozen_string_literal: true

require "rails_helper"

RSpec.describe Check::Github::RepoHasRubocopTodos do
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
    create(:github_repo_rubocop_todos_check)
  end

  def repo_errors(repo)
    check = build_check(repo:)
    check.validate
    check.errors[:repo]
  end

  it_behaves_like "a GitHub repo check", lookup: :file_contents

  describe "validation" do
    it "adds an error when the repo has no todo file" do
      expect(repo_errors("rails/no-files"))
        .to eq(["has no .rubocop_todo.yml file"])
    end

    it "adds an error when the app can't read the repo's files" do
      expect(repo_errors("rails/no-app")).to eq(
        ["can't be read until the Notice GitHub App is installed on it"],
      )
    end

    it "does not look the repo up again for the same repo" do
      check = build_check(repo: "rails/rails")
      expect(check.integration).to receive(:file_contents).once.and_return("")

      2.times { check.next_step }
    end
  end

  describe "#next_count" do
    # The fake file also has a line that only mentions an offense count.
    it "adds up the offense counts in the todo file" do
      expect(build_check(repo: "rails/rails").next_count).to eq(5)
    end

    it "returns 0 for an empty todo file" do
      expect(build_check(repo: "rails/empty-files").next_count).to eq(0)
    end

    it "raises Github::NotFoundError when the file is gone" do
      check = build_check(repo: "rails/no-files")

      expect { check.next_count }.to raise_error(Github::NotFoundError)
    end
  end

  describe "#default_name" do
    it "names the repo's RuboCop todos" do
      check = build_check(repo: "rails/rails")

      expect(check.default_name).to eq("rails/rails RuboCop todos")
    end
  end

  describe "#url" do
    it "links to the repo's todo file" do
      check = build_check(repo: "rails/rails")

      expect(check.url).to eq("/github/rails/rails/blob/HEAD/.rubocop_todo.yml")
    end
  end
end
