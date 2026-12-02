# frozen_string_literal: true

# Opens each check's source in its own tab. Manual checks are left out,
# since their link is to a page in this app. Not shown when no checks are
# left to open.
class Components::OpenAllButton < Components::Base
  def initialize(checks:)
    super()
    @urls = checks.reject(&:manual?).map(&:url)
  end

  def view_template
    return if @urls.empty?

    button(type: "button", class: "btn btn-small", data:) do
      plain("Open all")
      whitespace
      Icon("fas", "external-link-alt", aria: { hidden: true })
    end
  end

  private

  def data
    {
      controller: "open-tabs",
      action: "open-tabs#open",
      open_tabs_urls_value: @urls.to_json,
    }
  end
end
