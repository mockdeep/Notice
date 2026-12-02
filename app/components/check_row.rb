# frozen_string_literal: true

# A check that's on target, shown as a row in the "On target" or "Up next"
# list. Up next rows pass the day the check will become active.
class Components::CheckRow < Components::Base
  def initialize(check:, active_on: nil)
    super()
    @check = check
    @active_on = active_on
  end

  def view_template
    li(class: ["check", "check-row"]) do
      status_icon
      name_and_source
      count
      active_label if @active_on
      goal unless @check.target.goal_reached?
      CheckActions(check: @check)
    end
  end

  private

  def status_icon
    counted = !@check.last_value.nil?
    classes = ["check-row-icon", ("check-row-icon-pending" unless counted)]

    span(class: classes) do
      Icon("fas", counted ? "check" : "minus", aria: { hidden: true })
    end
  end

  def name_and_source
    span(class: "check-row-name") do
      span(class: "check-name") { @check.name }
      span(class: "check-service") { @check.service }
      CheckError(check: @check)
    end
  end

  def count
    span(class: "check-row-count") do
      if @check.last_value.nil?
        plain("Not counted yet")
      else
        strong { @check.last_value.to_s }
        plain(" of #{@check.target_value}")
      end
    end
  end

  def active_label
    span(class: "check-row-due") do
      Icon("fas", "clock", aria: { hidden: true })
      plain("Active #{day_name}")
    end
  end

  def day_name
    today = Time.zone.today
    return "today" if @active_on == today
    return "tomorrow" if @active_on == today + 1

    @active_on.strftime("%a")
  end

  # Shown while the target is still dropping toward its goal target, with a
  # button to lower it early.
  def goal
    span(class: "check-row-goal") do
      Icon("fas", "arrow-down", aria: { hidden: true })
      plain("goal #{@check.target.goal_value}")
    end

    button_to(
      "Lower target",
      target_refreshes_path(target_id: @check.target.id),
      class: "btn btn-small",
      aria: { label: "Lower target for #{@check.name}" },
    )
  end
end
