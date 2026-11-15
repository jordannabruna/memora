module ApplicationCable
  # Base class for the app's own channels. Turbo's stream channel is all the app uses today.
  class Channel < ActionCable::Channel::Base
  end
end
