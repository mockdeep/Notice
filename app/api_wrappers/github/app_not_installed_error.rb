# frozen_string_literal: true

# The GitHub App is not installed on the repo, or lacks a permission, so
# its Dependabot alerts or files are hidden.
class Github::AppNotInstalledError < Github::NotFoundError; end
