# Erases the accounts whose regret window is over (User::DELETION_WINDOW). Each goes through its
# own EraseAccountJob — the same path as "delete now", so the two can't drift — which also keeps an
# account that fails from holding back the others, and retries it on its own.
#
# An account enqueued twice (a run before the previous one's jobs finished) is harmless: the second
# job finds it gone, or no longer requested, and does nothing.
class EraseDueAccountsJob < ApplicationJob
  def perform
    User.due_for_erasure.find_each { |user| EraseAccountJob.perform_later(user) }
  end
end
