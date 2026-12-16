# frozen_string_literal: true

class TrelloChecksController < ApplicationController
  CHECK_CLASSES = {
    "list_cards" => Check::Trello::ListHasCards,
    "checklist_items" => Check::Trello::ChecklistHasItems,
  }.freeze

  def new
    render(new_view)
  end

  def create
    if check.save
      Check::Refresh.call(check)
      redirect_to(checks_path)
    else
      render(new_view, status: :unprocessable_content)
    end
  end

  private

  def new_view
    Views::TrelloChecks::New.new(check:, integration:, check_type:)
  end

  def check
    @check ||= check_class.new(check_params)
  end

  def check_type
    params.expect(:check_type)
  end

  def check_class
    CHECK_CLASSES[check_type] || (raise ActionController::BadRequest)
  end

  def integration
    @integration ||= current_user.integrations.trello.find(integration_id)
  end

  def integration_id
    params.expect(:trello_integration_id)
  end

  def base_params
    {
      user: current_user,
      integration:,
      target_attributes: {},
    }
  end

  def check_params
    check_params =
      if params.key?(:check)
        params.expect(check: [*check_class::STEPS, :group_id, :new_group_name])
      else
        {}
      end
    check_params
      .reverse_merge(group_id: current_user.groups.first.id)
      .merge(base_params)
  end
end
