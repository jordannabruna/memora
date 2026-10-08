# What the detail screen shows while an album has no photos. An empty album is a normal state of
# the product — creating the memory and adding photos are separate moments, often days apart —
# so this reads as an invitation, never as an error or an unfinished form.
class EmptyAlbumComponent < ViewComponent::Base
  # The call to action under the invitation (e.g. the add-photos button), when there is one.
  renders_one :action
end
