# Per-request state. Current.user is the single point every controller and view reads to know
# who's logged in — set once in ApplicationController, never the session directly.
class Current < ActiveSupport::CurrentAttributes
  attribute :user
end
