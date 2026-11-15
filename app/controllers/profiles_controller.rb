# The profile screen: the first one about the person rather than the collection. Shows the name,
# email and avatar that came from Google and how much has been kept; only the display name can be
# changed here. Always Current.user's own — there is no id to point at anyone else's.
class ProfilesController < ApplicationController
  before_action :set_user

  # The person's data and the size of their collection.
  def show
  end

  # Saves a new display name, which the next login keeps (User.from_omniauth). The email isn't
  # accepted even if sent: it's the identity that came from Google.
  def update
    @user.assign_attributes(profile_params)

    if @user.save(context: :profile)
      redirect_to profile_path, notice: "Nome atualizado."
    else
      render :show, status: :unprocessable_content
    end
  end

  private

  # The signed-in person.
  def set_user
    @user = Current.user
  end

  # Only the display name is editable.
  def profile_params
    params.expect(user: [ :name ])
  end
end
