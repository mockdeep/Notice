# frozen_string_literal: true

class GithubIntegrationsController < ApplicationController
  include ReconnectsIntegration

  def new
    integration = current_user.integrations.github.first
    if integration && !integration.needs_reconnect?
      redirect_to(github_integration_check_types_path(integration))
    else
      url = github_authorize_url
      render(Views::GithubIntegrations::New.new(authorize_url: url))
    end
  end

  def create
    if session.delete(:github_state) != params[:state]
      raise ActionController::RoutingError, "Not Found"
    end

    integration = Integration::Github.find_or_initialize_by(user: current_user)
    if integration.needs_reconnect?
      reconnect(integration)
    else
      integration.update!(code:)
      redirect_to(github_integration_check_types_path(integration))
    end
  end

  private

  def code
    params.fetch(:code)
  end

  def reconnect(integration)
    integration.update!(code:, needs_reconnect: false)
    reconnected(integration)
  end

  def github_authorize_url
    session[:github_state] = SecureRandom.hex(16)
    Integration::Github.authorize_url(state: session[:github_state])
  end
end
