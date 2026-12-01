# Finishing or skipping the tutorial — both record that the person has been through it, so it
# isn't shown again on the next sign-in. A resource of its own under the tutorial rather than a
# custom action on it.
class Tutorials::CompletionsController < ApplicationController
  # Records it and sends the person on: to their first memory when the last step offered it, to the
  # timeline otherwise (skipping included). 303, so Turbo follows with a GET.
  def create
    Current.user.see_tutorial!
    Analytics.capture(Current.user, "tutorial_finished", skipped: params[:skipped].present?)
    redirect_to(params[:next] == "new_memory" ? new_memory_path : root_path, status: :see_other)
  end
end
