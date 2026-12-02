# frozen_string_literal: true

# GitHub sign-in moved from an OAuth app to a GitHub App. Old tokens have
# no refresh token, so everyone signs in again.
class FlagGithubIntegrationsForReconnect < ActiveRecord::Migration[8.1]
  def up
    # A one-off update on a small table.
    safety_assured do
      execute(<<~SQL.squish)
        UPDATE integrations SET needs_reconnect = true
        WHERE type = 'Integration::Github'
      SQL
    end
  end

  def down
    # Nothing to undo: flagged users just reconnect.
  end
end
