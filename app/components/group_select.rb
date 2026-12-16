# frozen_string_literal: true

# A group dropdown for check forms. Its last choice, "New group", shows a
# field to name a new group, which is created when the check saves. The
# field is disabled while hidden so its value isn't sent.
class Components::GroupSelect < Components::Base
  def initialize(form:)
    super()
    @form = form
  end

  def view_template
    div(data: { controller: "group-select" }) do
      group_field
      new_group_field
    end
  end

  private

  def group_field
    div(class: "field") do
      @form.label(:group_id, "Group")
      selected = @form.object.group_id.to_s
      @form.select(:group_id, options, { selected: }, data: select_data)
    end
  end

  def new_group_field
    div(class: "field", hidden: !new_group?, data: field_data) do
      @form.label(:new_group_name)
      @form.text_field(:new_group_name, disabled: !new_group?, data: input_data)
    end
  end

  def options
    groups = current_user.groups.order(:name).map { [it.name, it.id] }
    groups + [["New group…", ""]]
  end

  # True when the form is shown again after a failed save with "New group"
  # picked.
  def new_group?
    @form.object.group_id.nil?
  end

  def select_data
    { action: "group-select#toggle", group_select_target: "select" }
  end

  def field_data
    { group_select_target: "field" }
  end

  def input_data
    { group_select_target: "input" }
  end
end
