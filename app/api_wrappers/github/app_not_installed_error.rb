# frozen_string_literal: true

# The GitHub App is not installed on the repo, so its Dependabot alerts
# are hidden.
class Github::AppNotInstalledError < Github::NotFoundError; end
