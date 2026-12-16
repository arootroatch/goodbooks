Capybara.server = :puma, { Silent: true }
Selenium::WebDriver.logger.level = :error

# Capybara 3.40 resets Chrome between tests with Storage.clearDataForOrigin(origin: "*"), which Chrome 159+
# rejects as an invalid URL. Clear cookies for every origin and storage for the app server's origin instead.
# Remove once a Capybara release stops sending the wildcard.
module ChromeStorageResetFix
  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    origin = Capybara.current_session.server&.base_url
    super(cmd, params.merge(origin: origin)) if origin
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageResetFix)
