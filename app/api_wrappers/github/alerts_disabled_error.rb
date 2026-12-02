# frozen_string_literal: true

# The repo has Dependabot alerts turned off. GitHub also says this when
# the user can't see a repo's alerts.
class Github::AlertsDisabledError < Github::NotFoundError; end
