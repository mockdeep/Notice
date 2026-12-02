# frozen_string_literal: true

class Views::Checks::Edit < Views::Base
  TARGET_HINTS = {
    value: "Notice flags this check when the count goes over this number.",
    delta: "The target drops by this much each interval until it reaches " \
           "the goal target. Use 0 to keep it fixed.",
    delta_interval_days: "How many days to wait between each drop.",
    goal_value: "The target won't drop below this.",
    floats: "When the count goes up, the target goes up too, so new items " \
            "don't put the check behind. Any room below the target is " \
            "used up first.",
  }.freeze
  def initialize(check:)
    @check = check
  end

  def view_template
    PageHeader(title: "Edit check", subtitle: @check.name)

    div(class: "form-card") do
      edit_form
      delete_button
    end
  end

  private

  def edit_form
    form_with(model: @check) do |form|
      ErrorExplanation(model: @check)

      field(form, :name) { form.text_field(:name, required: true) }
      GroupSelect(form:)

      form.fields_for(:target) { |target_form| target_fields(target_form) }

      div(class: "actions") { form.submit("Save changes") }
    end
  end

  def delete_button
    confirm = "Delete check? #{@check.name}"
    form = { data: { turbo: true, turbo_confirm: confirm } }
    options = { method: :delete, class: "btn-danger", form: }

    div(class: "danger-zone") do
      button_to("Delete check", check_path(@check), **options)
    end
  end

  def target_fields(form)
    current_count
    target_field(form, :value, "Target")
    target_field(form, :delta, "Delta")
    target_field(form, :delta_interval_days, "Delta interval (days)")
    target_field(form, :goal_value, "Goal target")
    floats_field(form)
  end

  def current_count
    div(class: "field") do
      if @check.last_value.nil?
        plain("Not counted yet")
      else
        plain("Current count: ")
        strong { @check.last_value.to_s }
      end
    end
  end

  def target_field(form, name, label)
    hint_id = hint_id(form, name)

    field(form, name, label) do
      form.number_field(name, required: true, aria: { describedby: hint_id })
      p(id: hint_id, class: "field-hint") { TARGET_HINTS[name] }
    end
  end

  def floats_field(form)
    hint_id = hint_id(form, :floats)

    div(class: "field field-checkbox") do
      form.label(:floats) do
        form.check_box(:floats, aria: { describedby: hint_id })
        plain(" Float with new items")
      end
      p(id: hint_id, class: "field-hint") { TARGET_HINTS[:floats] }
    end
  end

  def hint_id(form, name)
    "#{form.field_id(name)}_hint"
  end

  def field(form, name, label = nil)
    div(class: "field") do
      form.label(name, label)
      yield
    end
  end
end
