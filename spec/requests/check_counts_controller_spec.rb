# frozen_string_literal: true

require "rails_helper"

RSpec.describe CheckCountsController do
  describe "#new" do
    it "renders the new count form" do
      check = create(:check)
      login_as(default_user)

      get(new_check_count_path(check), params: { check_id: check.id })

      expect(rendered).to have_text("Enter count")
    end
  end

  describe "#create" do
    context "when params are valid" do
      it "creates a new count" do
        check = create(:check)
        login_as(default_user)
        params = { count: { value: 5 } }

        expect { post(check_counts_path(check), params:) }
          .to change { check.reload.last_value }.from(nil).to(5)
      end

      it "floats the target with the new count" do
        check = create(:check, value: 5, target_value: 5, target_floats: true)
        login_as(default_user)
        params = { count: { value: 8 } }

        expect { post(check_counts_path(check), params:) }
          .to change { check.target.reload.value }.from(5).to(8)
      end

      it "flashes a success message" do
        check = create(:check)
        login_as(default_user)
        params = { count: { value: 5 } }

        post(check_counts_path(check), params:)

        expect(flash[:success]).to eq("Count updated")
      end

      it "redirects to checks/index" do
        check = create(:check)
        login_as(default_user)
        params = { count: { value: 5 } }

        post(check_counts_path(check), params:)

        expect(response).to redirect_to(checks_path)
      end
    end

    context "when params are invalid" do
      it "flashes an error message" do
        check = create(:check)
        login_as(default_user)
        params = { count: { value: nil } }

        post(check_counts_path(check), params:)

        expect(rendered).to have_text("Unable to update count")
      end

      it "renders the new count form" do
        check = create(:check)
        login_as(default_user)
        params = { count: { value: nil } }

        post(check_counts_path(check), params:)

        expect(rendered).to have_text("Enter count")
      end
    end
  end
end
