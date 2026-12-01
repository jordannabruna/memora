# The first-use tutorial: four short steps on what a memory is, adding photos, putting the album
# together and coming back to it. Shown on the first sign-in (SessionsController#create) and from
# the profile or the empty timeline whenever the person wants to see it again. Full-screen, like
# the login carousel it follows, so it uses the layout without the app's chrome.
class TutorialsController < ApplicationController
  layout "sessions"

  # The steps. Whether the person has memories decides where the last step takes them.
  def show
    @first_memory = !Current.user.memories.exists?
  end
end
