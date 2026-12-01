# Finishing or skipping the tutorial — both record that the person has been through it, so it
# isn't shown again on the next sign-in. A resource of its own under the tutorial rather than a
# custom action on it.
class Tutorials::CompletionsController < ApplicationController
  # How many steps the tutorial has, the only values a skipped step can take.
  STEPS = 1..4

  # Records it and sends the person on: to their first memory when the last step offered it, to the
  # timeline otherwise (skipping included). 303, so Turbo follows with a GET.
  def create
    Current.user.see_tutorial!
    Analytics.capture(Current.user, "tutorial_finished", completion_properties)
    redirect_to(params[:next] == "new_memory" ? new_memory_path : root_path, status: :see_other)
  end

  private

  # Whether the person skipped and, if so, on which step: where people give up on the tutorial is
  # what tells whether it is too long. A step outside the tutorial's is left out rather than trusted.
  def completion_properties
    skipped = params[:skipped].present?
    step = params[:step].to_i
    skipped && STEPS.cover?(step) ? { skipped:, step: } : { skipped: }
  end
end
