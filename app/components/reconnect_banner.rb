# frozen_string_literal: true

# Shown when a connection's login stopped working, so its checks can't
# refresh until the user signs in again.
class Components::ReconnectBanner < Components::Base
  RECONNECT_PATHS = {
    "Integration::Trello" => :new_trello_integration_path,
    "Integration::Github" => :new_github_integration_path,
  }.freeze

  def initialize(integration:)
    super()
    @integration = integration
  end

  def view_template
    div(class: "flash-error", role: "alert") do
      plain(translate(:message, service: @integration.service))
      whitespace
      link_to(translate(:link), reconnect_path)
    end
  end

  private

  def reconnect_path
    public_send(RECONNECT_PATHS[@integration.type])
  end

  def translate(key, **)
    I18n.t(key, scope: [:components, :reconnect_banner], **)
  end
end
