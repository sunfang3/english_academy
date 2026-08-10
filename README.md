# EnglishAcademy

## Luma reading platform

中文使用说明见 [Luma 用户手册](docs/user-manual.zh-CN.md)。

The application now includes the first complete learning loop for Chinese middle-school ESL readers:

- Import learner-owned EPUB or text-based PDF books (25 MB maximum).
- Extract ordered chapters and asynchronously generate chapter companion lists for words, phrases, and idioms.
- Read in an immersive eight-line page, select an unfamiliar word or phrase, and receive a contextual Chinese explanation without leaving the story.
- Intentionally save or remove contextual explanations in a searchable **My Words** list with the original sentence and chapter source.
- Persist each anonymous learner's current chapter, page, percentage, word lookups, and saved vocabulary in SQLite.

DeepSeek uses the OpenAI-compatible Chat Completions endpoint. Store its settings in Rails credentials:

```yaml
# bin/rails credentials:edit
deepseek:
  api_key: your-key
  model: deepseek-v4-flash
```

The application does not read `DEEPSEEK_API_KEY` or `DEEPSEEK_MODEL` from the process environment. The reader uses non-thinking JSON mode for fast, structured popup explanations. With a blank credential API key, imports and the included public-domain demo still work with a small deterministic companion fallback, which makes local development and tests network-independent.

Load the sample book with `bin/rails db:seed`. Imported files are private to the browser's signed learner identity; the sample book is shared.

Rails application scaffolded from the **Plexy** template (Litestack edition): Phlex UI, DaisyUI, Hotwire, and an all-SQLite data plane via [sunfang3/litestack](https://github.com/sunfang3/litestack) **1.1+** (GitHub Packages) plus optional [Honker](https://honker.dev).

## Stack

| Layer | Choice |
| --- | --- |
| Runtime | **Ruby 4.0+** (`.ruby-version`), **Rails ~> 8.1** |
| Web server | **Puma** |
| Database | **Litedb** (SQLite via Litestack), not PostgreSQL |
| Cache | **Litecache** (+ Honker L1 invalidate in production) |
| Background jobs | **Litejob** (in-process; Honker claim/ack + wake) |
| Action Cable | **Litecable** (Honker transport), mounted at `/cable` |
| Full-text search | **Litesearch** (built-in tokenizers; optional Chinese/Pinyin via libsimple) |
| Vector search | **Litevector** (optional, vectorlite extension) |
| Peer gem | **Honker** `0.4.0` (GitHub Packages) |
| Front-end | **Hotwire** (Turbo + Stimulus), **importmap-rails**, **Propshaft** |
| CSS | **Tailwind CSS** + **DaisyUI** (`bin/tailwindcss` → `/usr/local/bin/tailwindcss`) |
| Views | **Phlex** (`phlex-rails`), with **phlex-reactive** and **phlex-forms** |
| Icons | **glyphs** + **rails_icons** (Lucide / Heroicons) |
| Deploy | **Tomo** (local git → remote release); optional Kamal leftover from Rails default |

There is **no Redis, Postgres, Solid Cache/Queue/Cable, or pgbus**. Durable files live under `storage/` (`config.litestack.data_path`).

## Gems: GitHub Packages (required)

This fork’s **litestack 1.1.1+** and **honker 0.4.0** are published to GitHub Packages under `sunfang3` (not the rubygems.org upstreams). Do not use bare `gem "litestack"` / `gem "honker"` without the Packages source, or `github:` git sources.

```ruby
# Gemfile
source "https://rubygems.org"

source "https://rubygems.pkg.github.com/sunfang3" do
  gem "litestack", "1.1.1"
  gem "honker", "0.4.0", require: false
end
```

```bash
# Classic PAT with at least read:packages
export BUNDLE_RUBYGEMS__PKG__GITHUB__COM="sunfang3:$PAT"
# or: bundle config set --local rubygems.pkg.github.com "sunfang3:$PAT"
bundle install
```

Local `.bundle/config` (gitignored) is written by the template when credentials are present.

## Requirements

- Ruby matching `.ruby-version` (or compatible 4.0.x)
- Bundler + GitHub Packages credentials (`BUNDLE_RUBYGEMS__PKG__GITHUB__COM` or `$PAT`)
- `/usr/local/bin/tailwindcss` (the system-wide Tailwind CSS CLI)
- Optional: `python3` + network if re-fetching Litestack native extensions

## Quick start

```bash
export BUNDLE_RUBYGEMS__PKG__GITHUB__COM="sunfang3:$PAT"
bin/setup --skip-server
bin/rails db:prepare
bin/dev
```

- App: [http://localhost:3000](http://localhost:3000)
- Health: `GET /up`
- Action Cable: `ws://localhost:3000/cable` (WebSocket upgrade only)

`bin/dev` runs `Procfile.dev`:

```
web: bin/rails server
css: bin/rails tailwindcss:watch
```

No `jobs:` process — Litejob runs inside the web process.

## Configuration

### Environment

`.env` (gitignored) is used by Tomo and local tooling:

```bash
APP_HOST=english_academy.fanglab.site
```

Optional:

```bash
# Override Litestack data root (default: Rails.root/storage via application.rb)
LITESTACK_DATA_PATH=/var/lib/english_academy
```

Packages auth for deploy is injected by Tomo (`BUNDLE_RUBYGEMS__PKG__GITHUB__COM` from `$PAT` or the same env var).

### Database paths

`config/database.yml` uses Litedb. Paths resolve as:

```text
storage/<env>/data.sqlite3
```

because `config.litestack.data_path = Rails.root.join("storage")` in `config/application.rb`.

### Litestack adapters

| Concern | Setting |
| --- | --- |
| Active Record | `adapter: litedb` |
| Cache | `:litecache` + `config/litecache.yml` (`l1` / `invalidate: honker`) |
| Active Job (production) | `:litejob` + `config/litejob.yml` (`backend` / `wakeup: honker`) |
| Active Job (test) | `:test` |
| Action Cable | `adapter: litecable`, `transport: honker` in `config/cable.yml` |

Honker status probe:

```bash
LITESTACK_HONKER_PATH=storage/development/queue.sqlite3 bundle exec rake litestack:honker:status
```

### Optional native extensions

Installed under `vendor/` (platform-specific `.so` / `.dylib`), wired in `config/initializers/litestack_extensions.rb`. **Fetch on each target OS** (dev macOS ≠ production Linux):

| Extension | Path pattern | Purpose |
| --- | --- | --- |
| libsimple | `vendor/simple/<platform>/` | Chinese / Pinyin FTS (`tokenizer :simple`) |
| vectorlite | `vendor/vectorlite/<platform>/` | Vector kNN (Litevector) |

Re-fetch from the app root if missing:

```bash
export LITESTACK_EXTENSION_ROOT="$PWD"
bundle exec ruby "$(bundle show litestack)/scripts/fetch_simple.rb"
bundle exec ruby "$(bundle show litestack)/scripts/fetch_vectorlite.rb"
```

Tomo `setup`/`deploy` runs `litestack:fetch_extensions` on the host so Linux binaries land in the release. Core stack works without these binaries.

## Project layout (UI)

| Path | Role |
| --- | --- |
| `app/components/base.rb` | Shared Phlex components (`DaisyUI`, `Glyphs`, `Forms`) |
| `app/views/base.rb` | Page views |
| `app/forms/application_form.rb` | phlex-forms base (`ApplicationForm`) |
| `app/components/counter.rb` | Example **phlex-reactive** component |
| `app/components/broadcasting.rb` | Peer Turbo stream helpers |
| `app/views/pages/home.rb` | Home page (`turbo_stream_from` + counter) |

Conventions:

- Components → `Components::*`
- Views → `Views::*`
- Prefer Phlex over ERB for new UI

Tailwind `@source` scans DaisyUI / phlex-forms gem sources via symlinks created by `bin/setup` (`vendor/daisyui-src`, `vendor/phlex-forms-src`).

## Development notes

```bash
# Migrations / schema
bin/rails db:prepare
bin/rails db:migrate

# Tests
bin/rails test

# Security / style (optional)
bin/brakeman
bin/rubocop

# phlex-reactive health
bin/rails phlex_reactive:doctor
```

### Action Cable mount

Routes explicitly mount cable (Rails 8.1 `LazyRouteSet` can drop the automatic mount on reload):

```ruby
mount ActionCable.server => "/cable"
```

Plain HTTP `GET /cable` without a WebSocket upgrade is expected to fail; clients must use WebSocket.

## Deployment (Tomo)

Config lives under `.tomo/`. Production env is set from `.env` (`APP_HOST`) plus generated secrets.

Slot for this app: **web5**, Puma port **3004**, host **english_academy.fanglab.site**.

```bash
bundle exec tomo setup   # first time
bundle exec tomo deploy
```

Production git remote (template default):

```text
ssh://web5@43.133.189.82:22020/home/web5/repos/english_academy.git
```

Important production details:

- `storage/` is a **linked** shared directory so SQLite / Litestack files survive releases
- Litejob runs **in-process** with Puma — no separate systemd job unit
- `BUNDLE_RUBYGEMS__PKG__GITHUB__COM` is set in Tomo `env_vars` so remote `bundle install` can pull Packages gems
- Native extensions are re-fetched on the Linux host during setup/deploy
- Ruby on the host: rbenv `4.0-jemalloc` (see `.tomo/config.rb`)

## What this app deliberately avoids

- PostgreSQL / `pg` / `DATABASE_URL` Postgres setup
- pgbus / PGMQ job workers
- Solid Cache, Solid Queue, Solid Cable
- Installing litestack from RubyGems.org or a git `github:` source
- Separate Redis for cache, jobs, or cable (unless you add it later)

## License

Application code follows the project’s own license; third-party gems keep their respective licenses.
