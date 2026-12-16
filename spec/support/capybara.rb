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

# Chrome 158+ can report an element lost to a page navigation as an UnknownError ("Node with given id does not
# belong to the document") instead of a stale element, which Capybara doesn't retry. Treat it as stale.
module ChromeDetachedNodeRetry
  # A module, because rescue only takes classes and modules; it matches through ===.
  module DetachedNode
    def self.===(error)
      error.is_a?(Selenium::WebDriver::Error::UnknownError) && error.message.include?("does not belong to the document")
    end
  end

  def invalid_element_errors
    @invalid_element_errors_with_detached ||= super + [ DetachedNode ]
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeDetachedNodeRetry)
