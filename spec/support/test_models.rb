# frozen_string_literal: true

module Test
  class Integration < Integration
    attr_writer :login_broken

    def login_broken?
      @login_broken == true
    end
  end

  class Check < Check
    def self.next_values
      @next_values ||= []
    end

    def next_count
      next_value = self.class.next_values.shift

      raise StandardError, "no next value provided" unless next_value
      raise next_value if next_value.is_a?(Exception)

      next_value
    end

    def service
      "test"
    end

    def icon
      ["fas", "test"]
    end

    def url
      "/test"
    end

    def message
      "test values"
    end
  end
end

RSpec.configure do |config|
  config.after do
    Test::Check.next_values.clear
  end
end
