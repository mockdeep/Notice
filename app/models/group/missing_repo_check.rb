# frozen_string_literal: true

# A repo check type a group's repo doesn't have yet. `unchecked` is true
# when GitHub gave an error while working out whether the type fits.
Group::MissingRepoCheck =
  Data.define(:repo, :check_class, :unchecked) do
    alias_method :unchecked?, :unchecked
  end
