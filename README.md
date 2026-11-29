# Memora

Web app for storing and curating personal memories as photo albums. Full product context lives in [`docs/kickoff.md`](docs/kickoff.md) (in Portuguese).

## Requirements

- Ruby, at the version pinned in [`.ruby-version`](.ruby-version)
- PostgreSQL
- **libvips >= 8.13** — Rails 8's Active Storage refuses to boot with older versions for safety reasons. Ubuntu 22.04 (jammy) only packages 8.12.1; if `vips --version` shows anything below 8.13, build it from source. Install the image libraries first: libvips only supports the formats whose development headers it finds at build time, and one built without them refuses those photos (a WebP upload, for one, would never be prepared):

  ```
  sudo apt install build-essential meson ninja-build pkg-config libglib2.0-dev libexpat1-dev \
    libjpeg-turbo8-dev libpng-dev libwebp-dev libexif-dev liblcms2-dev
  ```

  ```
  curl -sSL -o vips.tar.xz https://github.com/libvips/libvips/releases/download/v8.18.6/vips-8.18.6.tar.xz
  tar xf vips.tar.xz && cd vips-8.18.6
  meson setup build --prefix="$HOME/.local"
  ninja -C build && ninja -C build install
  ```

  Check that the build reads all three formats the app accepts — each line should end in `true`:

  ```
  vips --vips-config | grep -E "JPEG load|PNG load|WebP load"
  ```

  Then add to your `.bashrc`/`.zshrc`:

  ```
  export LD_LIBRARY_PATH="$HOME/.local/lib/x86_64-linux-gnu:$LD_LIBRARY_PATH"
  export PKG_CONFIG_PATH="$HOME/.local/lib/x86_64-linux-gnu/pkgconfig:$PKG_CONFIG_PATH"
  ```

## Initial setup

```
git clone git@github.com:jordannabruna/memora.git
cd memora
bin/setup
```

`bin/setup` installs gems, creates and prepares the `memora_development` and `memora_test` databases, and clears old logs/tmp files. If your PostgreSQL role doesn't exist yet:

```
sudo -u postgres createuser -s $(whoami)
```

## Running the app

```
bin/dev
```

Serves the app at [http://localhost:3000](http://localhost:3000).

To test Solid Queue running inside Puma (production behavior on Render):

```
SOLID_QUEUE_IN_PUMA=1 bin/dev
```

## Running tests

```
bin/rspec
```

System specs drive headless Chrome via Selenium — Selenium Manager resolves the browser driver automatically as long as Chrome is installed locally.

## Code quality

```
bin/rubocop        # style (rubocop-rails-omakase)
bin/brakeman -q    # security static analysis
bin/bundler-audit  # gems with known vulnerabilities
```

`bin/ci` runs all of the above plus the test suite. The same checks run on every pull request and on `main` via GitHub Actions ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)).

## Project docs

- [`docs/kickoff.md`](docs/kickoff.md) — cross-cutting product decisions
- [Shortcut](https://app.shortcut.com/memora) — epics, stories, and acceptance criteria
