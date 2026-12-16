# frozen_string_literal: true

require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Notice
end

# Configuration for the application, engines, and railties goes here.
#
# These settings can be overridden in specific environments using the files
# in config/environments, which are processed later.
#
# config.time_zone = "Central Time (US & Canada)"
# config.eager_load_paths << Rails.root.join("extras")
class Notice::Application < Rails::Application
  # Initialize configuration defaults for originally generated Rails version.
  config.load_defaults(7.0)

  # Configuration for the application, engines, and railties goes here.
  #
  # These settings can be overridden in specific environments using the files
  # in config/environments, which are processed later.
  #
  # config.time_zone = "Central Time (US & Canada)"
  # config.eager_load_paths << Rails.root.join("extras")

  config.active_job.queue_adapter = :solid_queue

  config.active_record.belongs_to_required_by_default = false

  config.solid_queue.clear_finished_jobs_after = 14.days

  # The dashboard is mounted behind AdminConstraint in config/routes.rb, so
  # it doesn't need HTTP basic auth.
  config.mission_control.jobs.http_basic_auth_enabled = false

  # Register the PWA service worker, which caches assets, serves an offline
  # page, and shows push notifications. Turned off in config/environments/test.rb.
  config.x.service_worker = true

  # Keys for sending push notifications. See .env.example. Push notifications
  # are turned off when they're missing.
  config.x.web_push.public_key = ENV.fetch("VAPID_PUBLIC_KEY", nil)
  config.x.web_push.private_key = ENV.fetch("VAPID_PRIVATE_KEY", nil)
  config.x.web_push.subject = ENV.fetch("VAPID_SUBJECT", nil)

  extra_paths = [
    Rails.root.join("app/models/nulls"),
    Rails.root.join("app/api_wrappers"),
    Rails.root.join("lib/route_constraints"),
  ]
  config.autoload_paths += extra_paths
  config.eager_load_paths += extra_paths
end
