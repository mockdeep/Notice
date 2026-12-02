# frozen_string_literal: true

require "rails_helper"

RSpec.describe Check::Refresh do
  it "creates the next count" do
    check = create(:check)
    Test::Check.next_values << 21

    described_class.call(check)

    expect(check.last_value).to eq(21)
  end

  it "floats the target with the new count" do
    check = create(:check, value: 5, target_value: 5, target_floats: true)
    Test::Check.next_values << 8

    described_class.call(check)

    expect(check.target.reload.value).to eq(8)
  end

  it "refreshes its target" do
    check = create(:check)
    Test::Check.next_values << 21

    expect { described_class.call(check) }
      .to invoke(:call).on(Target::Refresh).with(check.target)
  end

  it "saves an error when the source is not found" do
    check = create(:check)
    Test::Check.next_values << Trello::NotFoundError.new

    described_class.call(check)

    expected = "Couldn't find this in test. It may have been deleted."
    expect(check.reload.refresh_error).to eq(expected)
  end

  it "keeps the last count when the source is not found" do
    check = create(:check, value: 4)
    Test::Check.next_values << Github::NotFoundError.new

    described_class.call(check)

    expect(check.reload.last_value).to eq(4)
  end

  it "clears the error after a successful refresh" do
    check = create(:check, refresh_error: "Gone")
    Test::Check.next_values << 3

    described_class.call(check)

    expect(check.reload.refresh_error).to be_nil
  end

  it "lets other API errors through" do
    check = create(:check)
    Test::Check.next_values << Trello::ApiError.new

    expect { described_class.call(check) }.to raise_error(Trello::ApiError)
  end

  it "skips checks whose connection needs a reconnect" do
    check = create(:check, value: 4)
    check.integration.update!(needs_reconnect: true)
    Test::Check.next_values << 9

    described_class.call(check)

    expect(check.reload.last_value).to eq(4)
  end

  it "marks the connection for reconnect when its login is rejected" do
    check = create(:check)
    check.integration.login_broken = true
    Test::Check.next_values << Trello::UnauthorizedError.new

    described_class.call(check)

    expect(check.integration.reload.needs_reconnect).to be(true)
  end

  it "marks the connection for reconnect when GitHub rejects its login" do
    check = create(:check)
    check.integration.login_broken = true
    Test::Check.next_values << Github::UnauthorizedError.new

    described_class.call(check)

    expect(check.integration.reload.needs_reconnect).to be(true)
  end

  it "saves a not found error when the login works but access is denied" do
    check = create(:check)
    check.integration.login_broken = false
    Test::Check.next_values << Trello::UnauthorizedError.new

    described_class.call(check)

    expect(check.reload.refresh_error).to start_with("Couldn't find this")
  end

  it "does not try to create a count for manual checks" do
    check = create(:manual_check)

    expect { described_class.call(check) }
      .not_to change(check, :last_value).from(nil)
  end
end
