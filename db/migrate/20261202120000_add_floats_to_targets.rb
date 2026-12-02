# frozen_string_literal: true

class AddFloatsToTargets < ActiveRecord::Migration[8.1]
  def change
    add_column :targets, :floats, :boolean, null: false, default: false
  end
end
