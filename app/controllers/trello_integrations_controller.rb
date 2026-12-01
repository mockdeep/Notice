# frozen_string_literal: true

class TrelloIntegrationsController < ApplicationController
  def new
    integration = current_user.integrations.trello.first
    if integration && !integration.needs_reconnect?
      redirect_to(trello_integration_check_types_path(integration))
    else
      url = trello_authorize_url
      render(Views::TrelloIntegrations::New.new(authorize_url: url))
    end
  end

  def create
    # first render needs JS to reformat "#" in URL to "?"
    unless params.key?(:token)
      return render(Views::TrelloIntegrations::Create.new)
    end

    integration = Integration::Trello.find_or_initialize_by(user: current_user)
    if integration.needs_reconnect?
      reconnect(integration)
    else
      integration.update!(member_token: token)
      redirect_to(trello_integration_check_types_path(integration))
    end
  end

  private

  def token
    params.fetch(:token)
  end

  def reconnect(integration)
    integration.update!(member_token: token, needs_reconnect: false)
    integration.checks.each do |check|
      CallableJob.perform_later("Check::Refresh", check)
    end

    flash[:success] = t(".reconnected")
    redirect_to(checks_path)
  end

  def trello_authorize_url
    return_url = trello_integrations_create_url
    Integration::Trello.authorize_url(return_url:)
  end
end
