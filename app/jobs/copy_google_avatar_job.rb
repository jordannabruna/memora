# Copies a person's Google avatar into the app's storage, in the background: an HTTP call to a
# third party inside the sign-in would make signing in hostage to Google's availability, for
# something that is only decoration. The domain decides whether and how (User#copy_avatar_from_google);
# the job only runs it.
class CopyGoogleAvatarJob < ApplicationJob
  # The account may be gone by the time the job runs; then there is nothing to copy for.
  discard_on ActiveJob::DeserializationError

  def perform(user)
    return if user.copy_avatar_from_google

    # Not an error: the account works and screens show the default avatar. The next sign-in tries again.
    Rails.logger.info("Google avatar not copied for user #{user.id}")
  end
end
