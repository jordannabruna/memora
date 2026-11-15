module ApplicationCable
  # The WebSocket connection Turbo Streams arrive through (the export's progress, for now). Only a
  # signed-in person connects, identified the same way as a request: by the user id in the session.
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    # Accepts the connection for the signed-in person, refuses anyone else.
    def connect
      self.current_user = User.find_by(id: request.session[:user_id]) || reject_unauthorized_connection
    end
  end
end
