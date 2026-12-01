# frozen_string_literal: true

class Views::TrelloChecks::New < Views::Base
  PICK_STEPS = {
    "board_id" => { label: "Board", options: :fetch_boards },
    "list_id" => { label: "List", options: :lists },
    "card_id" => { label: "Card", options: :cards_with_checklists },
    "checklist_id" => { label: "Checklist", options: :checklists },
  }.freeze

  def initialize(check:, integration:, check_type:)
    super()
    @check = check
    @integration = integration
    @check_type = check_type
  end

  def view_template
    step = @check.next_step
    pick_step = PICK_STEPS[step]

    if pick_step
      pick(step, **pick_step)
    else
      name_step
    end
  end

  private

  def pick(step, label:, options:)
    options = @check.public_send(options)

    step_form("Pick a #{label.downcase}") do |form|
      form.label(step, label)
      form.collection_select(step, options, :id, :name)
      empty_hint if step == "card_id" && options.empty?
    end
  end

  def empty_hint
    p(class: "field-hint") do
      I18n.t("views.trello_checks.new.no_cards_with_checklists")
    end
  end

  def step_form(title)
    PageHeader(title:)

    div(class: "form-card") do
      form_with(model: @check, url: step_path, method: :get) do |form|
        hidden_fields(form)
        div(class: "field") { yield(form) }
        div(class: "actions") { form.submit("Next") }
      end
    end
  end

  def name_step
    url = trello_integration_checks_path(@integration)

    CheckNameForm(check: @check, url:) { |form| hidden_fields(form) }
  end

  # Carries the check type and the picks made so far to the next step.
  def hidden_fields(form)
    input(type: "hidden", name: "check_type", value: @check_type)
    picked_steps.each { |step| form.hidden_field(step) }
  end

  def picked_steps
    PICK_STEPS.keys.select { |step| @check.try(step).present? }
  end

  def step_path
    new_trello_integration_check_path(@integration)
  end
end
