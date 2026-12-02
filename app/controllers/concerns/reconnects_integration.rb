# frozen_string_literal: true

# For integration controllers: what happens after a user signs in again to
# an integration that had lost access.
module ReconnectsIntegration
  private

  def reconnected(integration)
    # Its checks stopped refreshing while it was disconnected.
    integration.checks.each do |check|
      CallableJob.perform_later("Check::Refresh", check)
    end

    flash[:success] =
      t("integrations.reconnected", service: integration.service)
    redirect_to(checks_path)
  end
end
