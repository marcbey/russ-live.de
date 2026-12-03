require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1440, 1000 ]

  def after_teardown
    page.raise_server_error!
  ensure
    # Chrome 158 rejects Capybara 3.40's wildcard storage reset. Quit the session
    # before Rails resets it, preserving isolation without that unsupported command.
    page.quit
    super
  end
end
