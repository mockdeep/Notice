# frozen_string_literal: true

require "rails_helper"

RSpec.describe User do
  it { is_expected.to have_many(:integrations).dependent(nil) }
  it { is_expected.to have_many(:checks).dependent(nil) }
  it { is_expected.to have_many(:targets).through(:checks) }
  it { is_expected.to have_many(:api_keys).dependent(nil) }
  it { is_expected.to have_many(:groups).dependent(nil) }

  it "creates a General group" do
    user = create(:user)

    expect(Group.where(user:).pluck(:name)).to eq(["General"])
  end

  it { is_expected.to validate_presence_of(:email) }
  it { is_expected.to have_secure_password }
  it { is_expected.to have_many(:push_subscriptions).dependent(:delete_all) }
  it { is_expected.to normalize(:email).from(" FO@bOOn.GL ").to("fo@boon.gl") }

  it do
    create(:user)

    expect(described_class.new)
      .to validate_uniqueness_of(:email).case_insensitive
  end

  it "allows good emails" do
    good_emails = [
      "b@b.com", "mrspicy+extra@yepyep.com", "you.are@atthe.museum"
    ]

    expect(described_class.new).to allow_values(*good_emails).for(:email)
  end

  it "does not allow bad emails" do
    bad_emails = ["b#b.com", "mrspicy>extra@yepyep.com", "blahbloo"]

    expect(described_class.new).not_to allow_values(bad_emails).for(:email)
  end

  describe "#logged_in?" do
    it "returns true" do
      expect(described_class.new.logged_in?).to be(true)
    end
  end

  describe "#admin?" do
    it "returns false" do
      expect(described_class.new.admin?).to be(false)
    end
  end

  describe "#notify" do
    def message = { title: "Hi", body: "Hello", path: "/account" }

    it "queues a notification for each of the user's subscriptions" do
      user = create(:user)
      create_list(:push_subscription, 2, user:)

      expect { user.notify(**message) }
        .to have_enqueued_job(PushNotificationJob).exactly(2).times
    end

    it "passes the subscription and message to the job" do
      subscription = create(:push_subscription)

      expect { subscription.user.notify(**message) }
        .to have_enqueued_job(PushNotificationJob).with(subscription, **message)
    end

    it "skips subscriptions the user is logged out of" do
      subscription = create(:push_subscription, active: false)

      expect { subscription.user.notify(**message) }.not_to have_enqueued_job
    end

    it "skips other users' subscriptions" do
      create(:push_subscription)

      expect { create(:user).notify(**message) }.not_to have_enqueued_job
    end
  end
end
