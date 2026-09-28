# Google's own "Sign in with Google" button (developers.google.com/identity/branding-guidelines).
# The logo, text and colors are fixed by Google's brand rules, not Memora's — an off-brand
# version risks rejection if the OAuth consent screen ever goes through Google's verification.
# Renders a button_to, not a link_to: the request phase only accepts POST.
class GoogleSignInButtonComponent < ViewComponent::Base
end
