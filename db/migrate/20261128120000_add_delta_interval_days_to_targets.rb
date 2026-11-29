# frozen_string_literal: true

class AddDeltaIntervalDaysToTargets < ActiveRecord::Migration[8.1]
  def change
    add_column :targets, :delta_interval_days, :integer, null: false, default: 1
  end
end
