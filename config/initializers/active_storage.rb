# Rails' direct-upload endpoint hands out a signed URL to write into the bucket, and it ships
# open: ActiveStorage::DirectUploadsController doesn't inherit from ApplicationController, so the
# app's authentication never runs for it. Left like that, anyone signed out could fill the bucket
# with files that are billed. This puts it behind the same session as every other screen.
Rails.application.config.to_prepare do
  ActiveStorage::DirectUploadsController.class_eval do
    include Authentication

    private

    # The caller here is the upload script, not a person navigating, so a signed-out request
    # gets a plain 401 instead of a redirect to the login screen.
    def require_authentication
      head :unauthorized unless Current.user
    end
  end
end

# The routes that serve files ship just as open, and their signed ids never expire: whoever has the
# link to a photo gets it, signed out and months later. These four — blobs and representations,
# redirect and proxy — answer only the file's owner (OwnedBlobAccess). The disk service's route is
# left alone: it only exists outside production and its own URLs already expire.
Rails.application.config.to_prepare do
  [
    ActiveStorage::Blobs::RedirectController, ActiveStorage::Blobs::ProxyController,
    ActiveStorage::Representations::RedirectController, ActiveStorage::Representations::ProxyController
  ].each { |controller| controller.include(OwnedBlobAccess) }

  # A representation is processed — generated on the spot if it doesn't exist — in a before_action
  # of its own, so it moves after the ownership check: nobody else's request makes the server
  # generate a variant.
  [ ActiveStorage::Representations::RedirectController, ActiveStorage::Representations::ProxyController ].each do |controller|
    controller.skip_before_action :set_representation
    controller.before_action :set_representation
  end

  # The proxy marks what it streams as cacheable by anyone, forever; a shared cache would then hand
  # one person's photo to the next. Cached by the browser only, now that the answer depends on who asks.
  [ ActiveStorage::Blobs::ProxyController, ActiveStorage::Representations::ProxyController ].each do |controller|
    controller.class_eval do
      private

      # Active Storage's http_cache_forever, never public.
      def http_cache_forever(public: false, &block)
        super(public: false, &block)
      end
    end
  end
end

# A variant's record only commits once its file is stored (StoredVariantRecord explains why).
Rails.application.config.to_prepare do
  ActiveStorage::VariantWithRecord.prepend(StoredVariantRecord)
end
