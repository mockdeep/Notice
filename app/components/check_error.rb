# frozen_string_literal: true

# Why a check's last refresh failed, when it's something the user can fix.
class Components::CheckError < Components::Base
  def initialize(check:)
    super()
    @check = check
  end

  def render?
    @check.refresh_error.present?
  end

  def view_template
    span(class: "check-error") do
      Icon("fas", "triangle-exclamation", aria: { hidden: true })
      plain(@check.refresh_error)
    end
  end
end
