# frozen_string_literal: true

class User < ApplicationRecord
  has_secure_password

  # User::Destroy deletes these, in the order the foreign keys need.
  has_many :integrations, dependent: nil
  has_many :checks, dependent: nil
  has_many :targets, through: :checks
  has_many :api_keys, dependent: nil
  has_many :groups, dependent: nil
  has_many(:push_subscriptions, dependent: :delete_all)

  normalizes :email, with: ->(email) { email.to_s.strip.downcase }

  validates :email,
            presence: true,
            uniqueness: true,
            format: URI::MailTo::EMAIL_REGEXP

  after_create { groups.create!(name: "General") }

  def logged_in?
    true
  end

  # Sends a push notification to each device the user turned notifications on
  # for and is still logged in on. `path` is the page to open when the
  # notification is clicked.
  def notify(title:, body:, path:)
    push_subscriptions.active.each do |subscription|
      PushNotificationJob.perform_later(subscription, title:, body:, path:)
    end
  end
end
