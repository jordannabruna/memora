# View helpers for the account deletion screens.
module AccountDeletionsHelper
  # The whole regret window, "30 dias", for the screens that come before it starts.
  def deletion_window
    pluralize(User::DELETION_WINDOW.in_days.to_i, "dia", plural: "dias")
  end

  # How long until a pending account is erased, "12 dias": whole days rounded up, never below one,
  # since the recurring job erases it within minutes of the window's end. Relative on purpose, like
  # the export's availability: the app runs in UTC, and a date would show the wrong day to someone
  # in Brazil late in the evening.
  def time_until_erasure(user)
    days = [ ((user.erases_at - Time.current) / 1.day).ceil, 1 ].max
    pluralize(days, "dia", plural: "dias")
  end
end
