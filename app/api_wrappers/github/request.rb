# frozen_string_literal: true

# Sends requests to GitHub and turns failures into Github errors.
module Github::Request
  extend self

  # GitHub answers 403 with these messages when we can't read a repo's
  # Dependabot alerts or files. Other 403s, like rate limits, stay
  # Github::ForbiddenError.
  FORBIDDEN_ERRORS = {
    "Resource not accessible by integration" => Github::AppNotInstalledError,
    "Dependabot alerts are disabled" => Github::AlertsDisabledError,
  }.freeze

  def get_json(url, **)
    json(:get, url, **)
  end

  def post_json(url, **)
    json(:post, url, **)
  end

  # Returns the response body as a string, for things that aren't JSON.
  def get_text(url, **)
    send_request(:get, url, **).body.to_s
  end

  # Follows `Link` headers and returns every page's items as one list.
  def get_all_pages(url, headers:)
    items = []
    while url
      response = send_request(:get, url, headers:)
      items.concat(parse_json(response.body))
      url = next_page_url(response)
    end
    items
  end

  private

  def json(method, url, **)
    parse_json(send_request(method, url, **).body)
  end

  def send_request(method, url, headers: {}, **)
    response = HTTP.timeout(connect: 5, read: 10)
      .headers(accept: "application/json", **headers)
      .public_send(method, url, **)
    raise_for_status(response)

    response
  rescue HTTP::Error => e
    raise Github::ApiError, "GitHub request failed: #{e.message}"
  end

  def parse_json(body)
    JSON.parse(body, symbolize_names: true)
  rescue JSON::ParserError => e
    raise Github::ApiError, "GitHub request failed: #{e.message}"
  end

  def raise_for_status(response)
    status = response.status
    return if status.success?

    body = response.body.to_s.truncate(200)
    raise error_class(status, body), "GitHub API error #{status.code}: #{body}"
  end

  def error_class(status, body)
    if status.not_found? then Github::NotFoundError
    elsif status.unauthorized? then Github::UnauthorizedError
    elsif status.forbidden? then forbidden_error_class(body)
    elsif status.code == 422 then Github::UnprocessableError
    else Github::ApiError
    end
  end

  def forbidden_error_class(body)
    _, error_class = FORBIDDEN_ERRORS.find { |text, _| body.include?(text) }
    error_class || Github::ForbiddenError
  end

  def next_page_url(response)
    response.headers["Link"].to_s[/<([^>]+)>;\s*rel="next"/, 1]
  end
end
