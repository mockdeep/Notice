# frozen_string_literal: true

require_relative "have_check"

class Matchers::HaveUpNextCheck < Matchers::HaveCheck
  private

  def name_selector
    ".checks-up-next #{NAME_SELECTOR}"
  end
end
