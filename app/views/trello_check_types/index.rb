# frozen_string_literal: true

class Views::TrelloCheckTypes::Index < Views::Base
  CHECK_TYPES = [
    { key: :list_cards, icon: ["fas", "table-columns"] },
    { key: :checklist_items, icon: ["fas", "list-check"] },
  ].freeze

  def initialize(integration:)
    super()
    @integration = integration
  end

  def view_template
    PageHeader(title: translate(:title), subtitle: translate(:subtitle))

    div(class: "source-options") do
      CHECK_TYPES.each { |check_type| check_type_option(**check_type) }
    end
  end

  private

  def check_type_option(key:, icon:)
    path = new_trello_integration_check_path(@integration, check_type: key)

    link_to(path, class: "source-option") do
      span(class: "source-option-icon") { Icon(*icon, aria: { hidden: true }) }
      span(class: "source-option-name") { translate(:name, key) }
      span(class: "source-option-about") { translate(:about, key) }
    end
  end

  def translate(key, *nested)
    I18n.t(key, scope: [:views, :trello_check_types, :index, *nested])
  end
end
