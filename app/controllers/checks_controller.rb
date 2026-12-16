# frozen_string_literal: true

class ChecksController < ApplicationController
  VALID_STATES = ["complete", "incomplete"].freeze
  CHECK_FIELDS = [:name, :group_id, :new_group_name, :refresh].freeze

  def index
    checks =
      current_user.checks.preload(:latest_count, :target, :integration, :group)
    targets = current_user.targets.unreached_goal

    render(
      Views::Checks::Index.new(checks:, unreached_goal_targets: targets),
    )
  end

  def show
    check = find_check(params[:id])
    return redirect_not_trello unless check.is_a?(Check::Trello::ListHasCards)

    render(Views::Checks::Show.new(check:, cards: check.cards))
  rescue Trello::ApiError
    redirect_to(checks_path, alert: trello_cards_error)
  end

  def new
    render(Views::Checks::New.new)
  end

  def edit
    render(Views::Checks::Edit.new(check: find_check(params[:id])))
  end

  def update
    check = find_check(params[:id])
    if check.update(check_params)
      flash[:success] = t(".success")
      redirect_to(checks_path)
    else
      flash.now[:error] = t(".error")
      render(Views::Checks::Edit.new(check:))
    end
  end

  def update_checklist_item
    check = find_check(params[:id])
    unless check.is_a?(Check::Trello::ListHasCards)
      return head(:unprocessable_content)
    end

    return head(:unprocessable_content) if VALID_STATES.exclude?(params[:state])

    check.update_checklist_item(**checklist_item_params)
    head(:ok)
  rescue Trello::ApiError
    head(:service_unavailable)
  end

  def destroy
    Check::Destroy.call(find_check(params[:id]))

    flash[:success] = t(".success")
    redirect_to(checks_path)
  end

  private

  def target_attributes
    [:value, :id, :delta, :delta_interval_days, :goal_value, :floats]
  end

  def check_params
    params.expect(check: [*CHECK_FIELDS, { target_attributes: }])
  end

  def find_check(id)
    current_user.checks.preload(:integration, :target).find(id)
  end

  def checklist_item_params
    {
      card_id: params[:cardId],
      item_id: params[:itemId],
      state: params[:state],
    }
  end

  def redirect_not_trello
    redirect_to(checks_path, alert: t("checks.show.not_trello"))
  end

  def trello_cards_error
    t("checks.show.trello_error")
  end
end
