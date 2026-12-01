# frozen_string_literal: true

class AddRefreshErrorToChecks < ActiveRecord::Migration[8.1]
  def change
    add_column :checks, :refresh_error, :text
  end
end
