# The system specs' headless Chrome has a mouse, so it matches (pointer: fine) and hides whatever
# is meant for a phone only, like the "Tirar foto" button. This turns on Chrome's touch emulation
# for the block, which makes the page match (pointer: coarse) as a phone does, and turns it off
# again afterwards: the browser is shared by every spec that runs after this one.
module TouchScreenHelpers
  # Runs the block in a browser that behaves as a touch screen.
  def on_a_touch_screen
    browser = page.driver.browser
    browser.execute_cdp("Emulation.setTouchEmulationEnabled", enabled: true, maxTouchPoints: 5)
    browser.execute_cdp("Emulation.setEmitTouchEventsForMouse", enabled: true, configuration: "mobile")
    yield
  ensure
    browser&.execute_cdp("Emulation.setEmitTouchEventsForMouse", enabled: false)
    browser&.execute_cdp("Emulation.setTouchEmulationEnabled", enabled: false)
  end
end

RSpec.configure do |config|
  config.include TouchScreenHelpers, type: :system
end
