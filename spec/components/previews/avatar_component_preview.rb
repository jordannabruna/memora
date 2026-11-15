class AvatarComponentPreview < ViewComponent::Preview
  # Without a Google avatar: the name's first letter, at the header's and the profile's sizes.
  def initial
    render_with_template(locals: { user: User.new(name: "Ana Souza") })
  end
end
