# frozen_string_literal: true

FactoryBot.define do
  factory(:check, class: "Test::Check") do
    transient do
      value { nil }
      target_delta { 0 }
      target_floats { false }
      target_value { 0 }
    end

    integration { default_integration }
    sequence(:name, 100) { |n| "Test Check #{n}" }
    target_attributes do
      { value: target_value, delta: target_delta, floats: target_floats }
    end
    user { integration.user }
    group { user.groups.first }

    after(:create) do |check, evaluator|
      if evaluator.value
        count = create(:count, check:, value: evaluator.value)
        check.update!(latest_count: count)
      end
    end
  end
end
