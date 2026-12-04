# frozen_string_literal: true

require "rails_helper"

RSpec.describe Integration::Github do
  def fake_implementation(&)
    require Rails.root.join("spec/support/fake_api/github/client")
    existing_class = described_class.client_class
    described_class.client_class = FakeApi::Github::Client
    freeze_time(&)
    described_class.client_class = existing_class
  end

  # The tokens the fake client hands out, as stored.
  def fake_tokens(prefix)
    {
      access_token: "#{prefix}-auth-token",
      refresh_token: "#{prefix}-refresh-token",
      access_token_expires_at: 8.hours.from_now.iso8601,
    }
  end

  describe "#code=" do
    it "exchanges the code for tokens" do
      fake_implementation do
        integration = described_class.new(code: "some_code")

        expect(integration).to have_attributes(fake_tokens("some"))
      end
    end
  end

  describe "token renewal" do
    def integration_expiring_at(time)
      create(
        :github_integration,
        access_token: "old-token",
        refresh_token: "old-refresh",
        access_token_expires_at: time.iso8601,
      )
    end

    it "renews and saves tokens that are about to expire" do
      fake_implementation do
        integration = integration_expiring_at(2.minutes.from_now)

        integration.count_assigned_pull_requests

        expect(integration.reload).to have_attributes(fake_tokens("new"))
      end
    end

    it "keeps tokens that aren't close to expiring" do
      fake_implementation do
        integration = integration_expiring_at(1.hour.from_now)

        integration.count_assigned_pull_requests

        expect(integration.reload.access_token).to eq("old-token")
      end
    end

    it "keeps tokens that never expire" do
      fake_implementation do
        integration = create(:github_integration, access_token: "old-token")

        integration.count_assigned_pull_requests

        expect(integration.reload.access_token).to eq("old-token")
      end
    end
  end

  describe "#file_exists?" do
    def file_exists?(integration, repo)
      integration.file_exists?(repo:, path: ".rubocop_todo.yml")
    end

    it "is true when GitHub has the file" do
      fake_implementation do
        expect(file_exists?(create(:github_integration), "rails/rails"))
          .to be(true)
      end
    end

    it "is false when the file is missing" do
      fake_implementation do
        expect(file_exists?(create(:github_integration), "rails/no-files"))
          .to be(false)
      end
    end

    it "is nil when GitHub gives an error" do
      fake_implementation do
        expect(file_exists?(create(:github_integration), "rails/file-errors"))
          .to be_nil
      end
    end

    it "only asks GitHub once for the same file" do
      fake_implementation do
        integration = create(:github_integration)
        expect(integration).to receive(:file_contents).once.and_return("")

        ["rails/rails", "Rails/Rails"].each { file_exists?(integration, it) }
      end
    end
  end

  describe "#login_broken?" do
    it "is always true, since GitHub only sends 401 for a bad token" do
      expect(described_class.new.login_broken?).to be(true)
    end
  end
end
