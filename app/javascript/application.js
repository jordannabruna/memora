// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import * as ActiveStorage from "@rails/activestorage"

// Turns every file field marked direct_upload into a browser-to-bucket upload: the file never
// passes through the web process.
ActiveStorage.start()

// Installability only — app/views/pwa/service-worker.js has no fetch/cache handler, so this
// never serves cached HTML or works offline (docs/kickoff.md §8).
if ("serviceWorker" in navigator) {
  navigator.serviceWorker.register("/service-worker.js")
}
