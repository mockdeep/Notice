# frozen_string_literal: true

class AddNeedsReconnectToIntegrations < ActiveRecord::Migration[8.1]
  def change
    add_column :integrations,
               :needs_reconnect,
               :boolean,
               null: false,
               default: false
  end
end
