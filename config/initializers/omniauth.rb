# Registers Google as the only OmniAuth provider. Client id/secret come from the OAuth client
# created in Google Cloud Console (Auth Platform > Clients).
Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2, ENV["GOOGLE_CLIENT_ID"], ENV["GOOGLE_CLIENT_SECRET"],
    scope: "email,profile", image_aspect_ratio: "square"
end
