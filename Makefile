# Copyright Layer5, Inc.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

include .github/build/Makefile.show-help.mk

#-----------------------------------------------------------------------------
# blowhorn.ai is a Hugo site with Docsy as a Hugo module, built like
# layer5io/docs. You need Go (Hugo modules), Node.js and npm (the pinned
# hugo-extended, postcss and Dart Sass come from package.json), Python 3 (checks)
# and make.
#
# MAIN TARGETS (the website targets of the blowhorn repository, mirrored so the
# two repositories share one vocabulary; the layer5io/docs names
# build-production, build-internal and preview-internal are kept as aliases)
#
#   setup              Install site dependencies (npm install).
#   build              Build locally with draft, future, and expired content.
#   build-preview      Build for a deploy preview (uses BASE_URL or DEPLOY_PRIME_URL).
#   site-build         Build for production. Pass BASE_URL=... to set the base URL.
#   site               Serve locally with live reload.
#   serve              Serve locally once, file watcher off (no live reload).
#   check-links        Check every local link, image and font in the built site.
#   check-deps         Verify required commands and local dependencies.
#   check-go           Verify Go is installed (required by Hugo Modules).
#
# BLOWHORN TARGETS (every CI step that runs repository logic is one of these;
# the workflows call the target, so `make <target>` reproduces that step)
#
#   setup-ci           Install the exact locked dependencies (npm ci), as CI does.
#   validate-html      Production build, then html-validate on every page.
#   check-third-party  Production build, then fail on any request to another host.
#   check-security-headers  Production build, then fail on a missing CSP, integrity hash or security.txt.
#   check-urls         Production build, then fail on a lost public URL or anchor.
#   site-check         Production build once, then validate-html, check-links,
#                      check-third-party, check-security-headers, check-urls, check-no-internal,
#                      check-theme, check-platform-docs, check-naming,
#                      check-action-matrix, check-platform-pages,
#                      check-download-links and check-install-cta (site.yml).
#   check-docs-readability Source check: fail if a docs page has more over-long
#                      blocks or sentences than data/docs_readability.json allows.
#   check-install-cta  Production build, then fail if a page (docs excepted)
#                      shows more than one teal primary in its main content,
#                      or an old install label ("Download free", "Get Blowhorn").
#   check-no-internal  Fail if the production build contains /internal/,
#                      or its offline search index is missing or contains /internal/.
#   check-platform-docs Production build, then fail if a supported platform
#                      lacks a docs page, a page skips the shared actions
#                      table, or a docs page carries a hand-written action list.
#   check-action-matrix Production build, then fail if the site action matrix
#                      (/integrations/actions/) or the docs all-actions table
#                      links to a dead page or anchor.
#   check-platform-pages Production build, then fail if a platform page drifts
#                      from data/platform_pages.json, leaks into the sitemap,
#                      llms.txt or search, or its script stops working.
#   check-api-reference Production build, then (once params.apiReference.spec is set)
#                      fail if the API reference page drifts from its spec, loses
#                      its "Not an HTTP API" notice or names the private repository.
#   check-tokens       Source check, no build: fail if static/assets/brand/
#                      tokens.json drifted from the product's marketing/brand/
#                      tokens.json, or .ui, .caption or .label in assets/css/site.css
#                      drifted from the token sizes. Passes (and checks nothing)
#                      when no product checkout is present (issue #436). Always
#                      fails when DESIGN.md's Foundations tables drifted from the
#                      site tokens; make design-foundations rewrites them.
#   api-reference-export
#                      Write the public API spec from a local OpenAPI file:
#                      make api-reference-export API_SPEC_SRC=path/to/openapi.yaml
#                      (docs/api-reference.md).
#   site-internal-build
#                      Internal build (hugo --environment internal, mounting
#                      BLOWHORN_DIR, default ../blowhorn) into public-internal/.
#                      BASE_URL=... sets the base URL (the deploy passes
#                      https://internal.blowhorn.ai/).
#   site-internal-search-check
#                      Verify the internal build includes Pagefind's UI and
#                      generated search index.
#   check-internal-tables
#                      Open every internal page that holds a table in headless
#                      Chrome and fail if one lacks a working Maximize button.
#   site, site-internal
#                      Live-reload servers for the two builds.
#   site-internal-deploy
#                      Run internal-site.yml (build, Cloudflare Access, Worker
#                      deploy at internal.blowhorn.ai, verify) and watch it:
#                      make site-internal-deploy [REF=<blowhorn ref>] [WATCH=0].
#   site-internal-poll Decide whether internal-site-auto.yml deploys (see
#                      .github/scripts/internal-poll.sh).
#   site-internal-access, site-internal-access-check, site-internal-worker-deploy,
#   site-internal-verify
#                      The steps of internal-site.yml (see docs/deploy.md).
#   test-internal-worker
#                      Unit tests for the internal Worker's Access token check.
#   test-scripts       Unit tests for the check scripts in .github/scripts/: test-scripts-site
#                      (site.yml), then test-scripts-workflows and test-cloud-auth-smoke
#                      (workflow-checks.yml).
#   test-cloud-auth-smoke
#                      cargo fmt --check, clippy with -D warnings and the unit tests of
#                      the Cloud auth smoke driver (a Rust crate). Outside CI it is
#                      skipped with a note when cargo is missing.
#   cloud-auth-smoke-build
#                      Release build of the Cloud auth smoke driver, before any
#                      cloud-auth-smoke.yml step that gets the smoke secrets.
#   workflow-check     actionlint on this repository's workflows.
#   pr-guards          Docs-sync pairing and em dash guard for pull requests
#                      (pr-guards.yml).
#   pr-docs-sync       Fail if content/en/docs/ changed without a matching
#                      blowhorn PR link or the site-only label.
#   pr-emdash          Fail if committed content added by the pull request
#                      contains an em dash.
#   copilot-pr-handle  Mark a Copilot draft PR ready and approve pending runs
#                      for its current head.
#   check              site-check, test-scripts and workflow-check.
#   ci                 setup-ci, then every check site.yml and workflow-checks.yml run.
#   dmg-check          Sanity-check a disk image: make dmg-check DMG=path/to/file.dmg
#   dmg-resolve, dmg-windows, dmg-download, dmg-cli, dmg-package, dmg-release,
#   dmg-pin-download, dmg-sync-docs
#                      The steps of publish-dmg.yml (see docs/distribution.md).
#   dmg-verify         Optional local macOS check of a packaged DMG's
#                      signature and staple; not part of publish-dmg.yml.
#   win11-runner-setup Install the pinned actions runner on the self-hosted
#                      win11 machine (W:\blowhorn-site-runner), once per version.
#   win11-build        Build the Windows preview on win11 through a one-time
#                      JIT runner: make win11-build REF=<product sha>
#                      VERSION=<X.Y.Z> [BRANCH=master] (see docs/distribution.md).
#   npm-fetch, npm-verify, npm-publish, npm-confirm
#                      The steps of publish-blowhorn-axi.yml (see docs/distribution.md).
#   product-ci         Run one suite of the private product repo's CI, printing
#                      only results and failing test ids:
#                      make product-ci SUITE=desktop|rust.
#   product-ci-log     Download and decrypt a failed suite's encrypted log:
#                      make product-ci-log RUN=<run id> SUITE=<suite>
#                      (see docs/distribution.md).
#   build-dmg-encrypt-log
#                      Encrypt a failed Mac build's redacted logs for upload
#                      (build-dmg-mac runs it): make build-dmg-encrypt-log JOB=<job>.
#   build-dmg-log      Download and decrypt a failed Mac build's encrypted log:
#                      make build-dmg-log RUN=<run id> JOB=signed|adhoc
#                      (see docs/distribution.md).
#   docs-sync          Sync the user docs from a blowhorn checkout
#                      into content/en/docs/: make docs-sync REF=<tag|branch|sha>
#                      (see docs/deploy.md).
#   docs-sync-base     Check out the docs-sync branch on the open sync PR's
#                      head, or on origin/master when none is open.
#   docs-sync-start-checks
#                      Start the site checks on the docs-sync branch after a
#                      sync: gh workflow run site.yml (see docs/deploy.md).
#   docs-sync-merge    Merge the sync pull request once its site checks
#                      pass, then start the master site run that deploys.
#   help               List every target with its description.
#   clean              Empty the build cache, reinstall dependencies, run 'site'.
#-----------------------------------------------------------------------------
# Fixed: the npm build and link-check scripts and site.yml all use public/.
override BUILD_DIR := public
HTML_VALIDATE_VERSION ?= 9.5.5
AJV_CLI_VERSION ?= 5.0.0
ACTIONLINT_VERSION ?= 1.7.12
BIN_DIR ?= .bin
# actionlint from PATH when installed; otherwise a pinned copy is downloaded into $(BIN_DIR),
# in a directory named for its version so a version bump never reuses the old binary.
ACTIONLINT ?= $(shell command -v actionlint 2>/dev/null)
ACTIONLINT_DIR = $(BIN_DIR)/actionlint-$(ACTIONLINT_VERSION)
# Every workflow file in this repo. A glob, so adding or deleting a workflow cannot make workflow-check fail with "no such file".
WORKFLOWS ?= $(sort $(wildcard .github/workflows/*.yml) $(wildcard .github/workflows/*.yaml))
# A blowhorn checkout for `make docs-sync` (the sync-docs.yml
# workflow checks the product repo out at this path).
SOURCE_DIR ?= product
# The private blowhorn clone that config/internal/hugo.toml mounts
# (module import github.com/blowhorn-ai/blowhorn, replaced with this directory).
BLOWHORN_DIR ?= ../blowhorn
# Resolved by the shell: make's abspath splits its argument on spaces. If the
# directory is missing the raw value is kept so check-blowhorn can name it.
BLOWHORN_ABS := $(shell cd "$(BLOWHORN_DIR)" 2>/dev/null && pwd || printf '%s' "$(BLOWHORN_DIR)")
BLOWHORN_MODULE := github.com/blowhorn-ai/blowhorn
DOCS_DIR ?= content/en/docs
# Where `make api-reference-export` writes the public API spec (the value of
# params.apiReference.spec in hugo.toml once the reference page is enabled).
API_SPEC_OUT ?= api/openapi.public.json
# Branch the sync-docs.yml workflow pushes and opens its pull request from.
SYNC_BRANCH ?= docs-sync
# The internal site's hosting workflow (site-internal-deploy) and its blowhorn ref.
INTERNAL_SITE_REPO ?= blowhorn-ai/blowhorn-site
INTERNAL_WORKFLOW ?= internal-site.yml
REF ?= master

# ---------------------------------------------------------------------------
# MAINTENANCE
# ---------------------------------------------------------------------------

## Verify required commands and local dependencies are present.
check-deps:
	@echo "Checking for npm, hugo and postcss (node_modules/.bin from 'make setup', or system installs) and Dart Sass (sass-embedded)..."
	@command -v npm > /dev/null || { echo "Error: 'npm' not found. Please install Node.js and npm."; exit 1; }
	@test -x node_modules/.bin/hugo || command -v hugo > /dev/null || { echo "Error: no 'hugo' found. Run 'make setup' for the pinned hugo-extended, or install Hugo (https://gohugo.io/installation/)."; exit 1; }
	@test -x node_modules/.bin/postcss || command -v postcss > /dev/null || { echo "Error: no 'postcss' found (Docsy's stylesheets need it). Run 'make setup'."; exit 1; }
	@tools/sass/sass --embedded --version > /dev/null 2>&1 || { echo "Error: tools/sass/sass cannot run sass-embedded's native Dart Sass (Hugo compiles Docsy's SCSS with it). Run 'make setup'."; exit 1; }
	@if test -x node_modules/.bin/hugo; then echo "hugo: node_modules/.bin/hugo (pinned)."; else echo "hugo: $$(command -v hugo) (system; 'make setup' installs the pinned one)."; fi
	@if test -x node_modules/.bin/postcss; then echo "postcss: node_modules/.bin/postcss (pinned)."; else echo "postcss: $$(command -v postcss) (system)."; fi
	@echo "sass: tools/sass/sass (pinned sass-embedded $$(tools/sass/sass --version))."
	@echo "Dependencies check passed."

## Verify Go is installed locally.
check-go:
	@echo "Checking if Go is installed..."
	@command -v go > /dev/null || { echo "Go is not installed. Please install it before proceeding."; exit 1; }
	@echo "Go is installed."

## Check every local link, image, font and srcset reference in a production build.
check-links: site-build
	npm run check:links

## List every target with its description.
help: show-help

# ---------------------------------------------------------------------------
# LOCAL BUILDS
# ---------------------------------------------------------------------------

## Install blowhorn.ai dependencies (the pinned Hugo extended, postcss and Dart Sass) on your local machine.
setup:
	npm install

## Install the exact locked dependencies from package-lock.json (npm ci), as CI does.
setup-ci:
	npm ci

## Build the site locally with draft, future, and expired content enabled.
build: check-go check-deps
	npm run build

## Build the site for a deploy preview.
build-preview: check-go check-deps
	npm run build:preview

## Save the originating pull request action, number and head SHA for the preview artifact.
site-preview-metadata:
	python3 .github/scripts/site_preview.py save

## Validate the downloaded preview against its workflow run and the current open PR.
site-preview-validate:
	python3 .github/scripts/site_preview.py validate

## Keep the six most recently updated previews on gh-pages; retry concurrent pushes.
site-preview-prune:
	python3 .github/scripts/site_preview.py prune

## Synchronize the validated production build to gh-pages, preserving PR previews.
site-publish:
	python3 .github/scripts/site_publish.py

## Build blowhorn.ai for production with optional base URL (what CI deploys).
site-build: check-go check-deps
	set -e; \
	if [ -n "$(BASE_URL)" ]; then \
		base_url="$(BASE_URL)"; \
		base_url="$${base_url%/}/"; \
		npm run build:production -- --baseURL "$$base_url"; \
	else \
		npm run build:production; \
	fi

## Build the internal site (only /internal/, mounted from the blowhorn clone at BLOWHORN_DIR, default ../blowhorn) into public-internal/. Pass BASE_URL=... to set the base URL.
site-internal-build: check-go check-deps check-blowhorn
	set -e; \
	if [ -n "$(BASE_URL)" ]; then \
		base_url="$(BASE_URL)"; \
		base_url="$${base_url%/}/"; \
		HUGO_MODULE_REPLACEMENTS="$(BLOWHORN_MODULE) -> $(BLOWHORN_ABS)" npm run build:internal -- --baseURL "$$base_url" && \
		npm run index:search:internal; \
	else \
		HUGO_MODULE_REPLACEMENTS="$(BLOWHORN_MODULE) -> $(BLOWHORN_ABS)" npm run build:internal && \
		npm run index:search:internal; \
	fi


.PHONY: site-internal-search-check site-internal-catalog-check check-internal-tables
## Fail unless the internal build contains Pagefind's UI and generated search index.
site-internal-search-check:
	@test -s public-internal/pagefind/pagefind-ui.js \
		&& test -s public-internal/pagefind/pagefind-ui.css \
		&& test -s public-internal/pagefind/pagefind-entry.json \
		&& find public-internal/pagefind -type f -name '*.pf_index' -print -quit | grep -q . \
		|| { echo "Internal Pagefind output is missing; rerun make site-internal-build."; exit 1; }

## Fail if the built internal catalog references a marketing-assets file missing from public-internal/: make site-internal-catalog-check (after site-internal-build).
site-internal-catalog-check:
	$(PYTHON) .github/scripts/check-internal-catalog.py

## Fail if a table on the built internal site (public-internal/) lacks the Maximize button, or the button does not open it: make check-internal-tables (after site-internal-build; needs Chrome).
check-internal-tables:
	python3 .github/scripts/check_internal_tables.py

## Build and run the site locally with live reload (draft and future content enabled).
site: check-go check-deps
	npm run site

## Serve the internal site at http://localhost:1313/internal/ with live reload, rendered in memory so public/ is never touched.
site-internal: check-go check-deps check-blowhorn
	@echo "Internal site: http://localhost:1313/internal/ (the root redirects there)"
	HUGO_MODULE_REPLACEMENTS="$(BLOWHORN_MODULE) -> $(BLOWHORN_ABS)" npm run _hugo -- server --cleanDestinationDir --environment internal --renderToMemory

# ---------------------------------------------------------------------------
# INTERNAL SITE HOSTING (internal-worker/, .github/workflows/internal-site.yml)
# ---------------------------------------------------------------------------

## Run internal-site.yml, which builds the internal site and deploys it to the blowhorn-internal Worker behind Cloudflare Access, then watch it: make site-internal-deploy [REF=<blowhorn ref>] [WATCH=0].
site-internal-deploy:
	@command -v gh > /dev/null || { echo "Error: gh not found (https://cli.github.com)."; exit 1; }
	gh workflow run $(INTERNAL_WORKFLOW) -R $(INTERNAL_SITE_REPO) -f blowhorn_ref="$(REF)"
	@if [ "$(WATCH)" != "0" ]; then \
		sleep 5; \
		run_id="$$(gh run list -R $(INTERNAL_SITE_REPO) --workflow $(INTERNAL_WORKFLOW) --event workflow_dispatch -L 1 --json databaseId --jq '.[0].databaseId')"; \
		echo "Watching run $$run_id"; \
		gh run watch "$$run_id" -R $(INTERNAL_SITE_REPO) --exit-status; \
	fi

## Decide whether internal-site-auto.yml deploys: always on push or dispatch; on schedule, only when blowhorn master changed a mounted path in the last 30 minutes (needs DMG_SOURCE_TOKEN).
site-internal-poll:
	.github/scripts/internal-poll.sh

## Read-only: confirm CLOUDFLARE_API_TOKEN can read Zero Trust, Access applications and policies, and Workers.
site-internal-access-check:
	python3 .github/scripts/internal_access.py check

## Create or update the Cloudflare Access application, allow policy and trusted-network bypass policy (internal-worker/access.json), then verify they are default-deny.
site-internal-access:
	python3 .github/scripts/internal_access.py ensure

## Deploy public-internal/ to the blowhorn-internal Worker (needs TEAM_DOMAIN and POLICY_AUD from site-internal-access), then confirm workers.dev is off.
site-internal-worker-deploy:
	.github/scripts/internal-deploy.sh
	python3 .github/scripts/internal_access.py verify-worker

## Fail unless unauthenticated requests to the internal hostname get the Cloudflare Access login, never a page.
site-internal-verify:
	.github/scripts/internal-verify.sh

## Unit tests for the internal Worker's Access token check.
test-internal-worker:
	node --test internal-worker/worker.test.mjs

## Fail unless BLOWHORN_DIR is a blowhorn clone with the internal sources.
check-blowhorn:
	@test -d "$(BLOWHORN_ABS)/marketing/strategy/hugo/strategy" || { echo "Error: no blowhorn clone at BLOWHORN_DIR=$(BLOWHORN_DIR) ($(BLOWHORN_ABS)). Clone it beside this repository (git clone https://github.com/blowhorn-ai/blowhorn ../blowhorn) or pass BLOWHORN_DIR=path/to/blowhorn."; exit 1; }


## Build and serve the site once with the file-watcher off (no live reload).
serve: check-go check-deps
	npm run serve

## Alias of site-build (the layer5io/docs name, kept working).
build-production: site-build

## Alias of site-internal-build (the layer5io/docs name, kept working).
build-internal: site-internal-build

## Alias of site-internal (the former name of the internal server).
preview-internal: site-internal

# ---------------------------------------------------------------------------
# CHECKS
# ---------------------------------------------------------------------------

## Build for production, then run html-validate on every page.
validate-html: site-build
	npx --no-install html-validate "$(BUILD_DIR)/**/*.html"

## Fail if a built page has two H1s, or a breadcrumb that repeats the H1. Defaults to public/ (BUILD_DIR is override-locked). Pass HEADINGS_DIR=public-internal after site-internal-build.
check-docs-headings:
	python3 .github/scripts/check_docs_headings.py $(or $(HEADINGS_DIR),$(BUILD_DIR))

## Source check, no build: fail if a docs page has more over-long blocks or sentences than its baseline in data/docs_readability.json allows (docs/docs-readability.md).
check-docs-readability:
	python3 .github/scripts/check_docs_readability.py

## Fail if a built docs page contains a <del> element (strikethrough is off in hugo.toml; issue #1146).
check-docs-strikethrough: site-build
	python3 .github/scripts/check_docs_strikethrough.py $(BUILD_DIR)

## Build for production, then fail if a page, or a stylesheet or script it loads, requests another host.
check-third-party: site-build
	python3 .github/scripts/check-third-party.py $(BUILD_DIR)

## Build for production, then fail if a page lost its Content-Security-Policy, a first-party script or stylesheet lost a matching integrity hash, or /.well-known/security.txt is missing, invalid or near expiry (docs/security-headers.md).
check-security-headers: site-build
	python3 .github/scripts/check_security_headers.py $(BUILD_DIR)

## Build for production, then fail if a published URL or anchor is gone.
check-urls: site-build
	python3 .github/scripts/check-site-contract.py $(BUILD_DIR)

## Validate every data file that has a JSON Schema in schemas/ (data/hero.json, data/machines.json, data/home_ai.json, data/pains.json, data/roles.json, data/use_cases.json, data/solutions.json, data/themes.json, data/integrations.json, data/hero_demo.json, data/action_examples.json, data/tells.json, data/support.json, data/docs_events.json, data/activity_feed.examples.json, internal-worker/access.json).
## Role, use-case and solution schemas $ref shared line/text/card types; ajv -r loads that file.
## data/docs_events.json $refs the docs event payload types in schemas/defs/docs-event.schema.json (ajv -r).
## check_action_examples.py also requires every shipped registry action to have an example.
check-schemas:
	npx --no-install ajv-cli validate --strict=false -s schemas/hero.schema.json -d data/hero.json
	npx --no-install ajv-cli validate --strict=false -s schemas/machines.schema.json -d data/machines.json
	npx --no-install ajv-cli validate --strict=false -s schemas/home_ai.schema.json -d data/home_ai.json
	npx --no-install ajv-cli validate --strict=false -s schemas/pains.schema.json -d data/pains.json
	npx --no-install ajv-cli validate --strict=false -s schemas/posture.schema.json -d data/posture.json
	npx --no-install ajv-cli validate --strict=false -s schemas/roles.schema.json -r schemas/defs/cast-page.schema.json -d data/roles.json
	npx --no-install ajv-cli validate --strict=false -s schemas/use_cases.schema.json -r schemas/defs/cast-page.schema.json -d data/use_cases.json
	npx --no-install ajv-cli validate --strict=false -s schemas/solutions.schema.json -r schemas/defs/cast-page.schema.json -d data/solutions.json
	npx --no-install ajv-cli validate --strict=false -s schemas/themes.schema.json -d data/themes.json
	npx --no-install ajv-cli validate --strict=false -s schemas/integrations.schema.json -d data/integrations.json
	npx --no-install ajv-cli validate --strict=false -s schemas/hero_demo.schema.json -d data/hero_demo.json
	npx --no-install ajv-cli validate --strict=false -r schemas/event_feed_page.schema.json -s schemas/activity_feed.examples.schema.json -d data/activity_feed.examples.json
	npx --no-install ajv-cli validate --strict=false -s schemas/app_links.schema.json -d data/app_links.json
	npx --no-install ajv-cli validate --strict=false -s schemas/action_examples.schema.json -d data/action_examples.json
	npx --no-install ajv-cli validate --strict=false -s schemas/tells.schema.json -d data/tells.json
	npx --no-install ajv-cli validate --strict=false -s schemas/docs_readability.schema.json -d data/docs_readability.json
	npx --no-install ajv-cli validate --strict=false -s schemas/support.schema.json -d data/support.json
	npx --no-install ajv-cli validate --strict=false -s schemas/social_links.schema.json -d data/social_links.json
	npx --no-install ajv-cli validate --strict=false -s schemas/docs_events.schema.json -r schemas/defs/docs-event.schema.json -d data/docs_events.json
	npx --no-install ajv-cli validate --strict=false -s schemas/internal_access.schema.json -d internal-worker/access.json
	npx --no-install ajv-cli validate --strict=false -s schemas/bookmarklet.schema.json -d data/bookmarklet.json
	npx --no-install ajv-cli validate --strict=false -s schemas/platform_page.schema.json -d data/platform_pages.json
	npx --no-install ajv-cli validate --strict=false -s schemas/download.schema.json -d data/download.json
	npx --no-install ajv-cli compile --strict=false --spec=draft2020 -s schemas/defs/confirmation-email.schema.json
	npx --no-install ajv-cli validate --strict=false --spec=draft2020 -s schemas/signup_email.schema.json -r schemas/defs/confirmation-email.schema.json -d signup-worker/email.config.json
	python3 .github/scripts/check_action_examples.py
	python3 .github/scripts/check_bookmarklet.py
	python3 .github/scripts/check_platform_pages.py --source

## Production build, then fail if / is not the home-page theme (themes.json default plus _index.md front matter), the Reveille preview lost today's look, or a theme-specific content file appeared outside content/en/home-reveille.md.
check-theme: site-build
	python3 .github/scripts/check_theme.py $(BUILD_DIR)

## Production build, then fail if a supported platform has no docs page, a platform docs page skips the shared actions table, or a docs page carries a hand-written action list.
check-platform-docs: site-build
	python3 .github/scripts/check_platform_docs.py $(BUILD_DIR)

## Production build, then fail if a link in the action matrix page or the docs all-actions table is dead.
check-action-matrix: site-build
	python3 .github/scripts/check_action_matrix.py $(BUILD_DIR)

## Production build, then fail if a platform page (/preview/platforms/<id>/) drifts from data/platform_pages.json, loses noindex, appears in the sitemap, llms.txt or search, is linked from another page, its call to action stops installing the extension, or its script stops swapping the activity type, playing the local stage's scenes once, paging the setups by hand or honouring reduced motion (docs/platform-pages.md).
check-platform-pages: site-build
	python3 .github/scripts/check_platform_pages.py $(BUILD_DIR)

## Build for production once, then validate-html, check-links, check-third-party and check-urls, plus check-schemas (what site.yml runs).
site-check: check-schemas validate-html check-docs-headings check-docs-readability check-docs-strikethrough check-links check-third-party check-security-headers check-urls check-no-internal check-theme check-platform-docs check-naming check-action-matrix check-platform-pages check-download-links check-download-page check-install-cta check-docs-layout check-feeds check-brand-kits check-tells check-tips check-api-reference check-tokens check-og-image

## Production build, then fail if any built page or script links to /releases/latest/download (an axi release can hold Latest; build download URLs from data/download.json).
check-download-links: site-build
	python3 .github/scripts/check_download_links.py $(BUILD_DIR)

## Production build, then fail if the built /download/ page's structure is wrong: setup step 1 (Mac, plus the Windows preview only with data/download.json windows), the Mac card's pinned version, the Windows card (preview or coming soon) and its waitlist form, the Blowhorn CLI and blowhorn-axi cards, or the Windows pointers card.
check-download-page: site-build
	python3 .github/scripts/check_download_page.py $(BUILD_DIR)

## Production build, then fail if a page shows more than one teal primary in its main content, or an old install label (issue #420), or if an "Enlist a computer" control is anything but the in-page button (issue #720). Docs are skipped; the home page is exempt from the single-primary limit (PRIMARY_EXEMPT), but not from old install labels or the Enlist rule.
check-install-cta: site-build
	python3 .github/scripts/check_install_cta.py $(BUILD_DIR)

## Production build, then open every docs page in headless Chrome at real screen sizes from 1440x900 to 320x568 and fail if a page scrolls sideways, code in a table cell wraps, a table is narrower than the content column, a key (first) column is wider than its widest cell, a paragraph has no measure, or (at 1440px) the content column is under 800px or out of line with the header (DESIGN.md "Tables and wide content"); also if the article title starts below the top half of the first screen, the docs nav is open on load or has no "Docs menu" button below 992px, the inline "On this page" is missing below 1280px, or below 992px the opened menu is too tall, hides the current page or does not close on Escape (DESIGN.md "Docs navigation on narrow screens"). Also fail if a legal page scrolls sideways or splits a short inline command (DESIGN.md "Docs reading"). Needs Google Chrome or Chromium (CHROME_BIN to pick one).
check-docs-layout: site-build
	python3 .github/scripts/check_docs_layout.py $(BUILD_DIR)

## Production build, then fail if the Brand page links a kit zip the build does not publish, or states its size wrong.
check-brand-kits: site-build
	python3 .github/scripts/check_brand_kits.py $(BUILD_DIR)

## Production build, then validate the Resources RSS feeds, including the desktop contract feed (issue #253, Part D).
check-feeds: site-build
	python3 .github/scripts/check_feeds.py $(BUILD_DIR)

## Source check, no build: fail if a published article or video lacks a column (blowhorn #1555), or a published tip lacks a video or a unique tipOrder (blowhorn #1554).
check-tips:
	python3 .github/scripts/check_tips.py

## Source check, no build: fail if static/assets/brand/tokens.json drifted from
## the product's marketing/brand/tokens.json, or .ui, .caption or .label in
## assets/css/site.css drifted from the token sizes (issue #436). Passes (and
## checks nothing) when no product checkout is present: plain CI has none, so
## run it where one exists, e.g. make check-tokens BLOWHORN_DIR=../blowhorn.
## Regenerate the site file from the product file with
## python3 .github/scripts/check_brand_tokens.py --write, then fix any CSS drift
## the check reports by hand.
check-tokens:
	python3 .github/scripts/check_brand_tokens.py
	python3 .github/scripts/check_design_foundations.py

## Rewrite DESIGN.md's Foundations tables (color, type, spacing, radius, stroke,
## shadow) from static/assets/brand/tokens.json. check-tokens fails until a
## token change is followed by this.
design-foundations:
	python3 .github/scripts/check_design_foundations.py --write


## Production build, then fail if the default 1200x630 Open Graph image is
## missing or not wired as the site-wide default (issue #703). Role pages must
## keep their own art.
check-og-image: site-build
	python3 .github/scripts/check_og_image.py $(BUILD_DIR)


## Production build, then fail if a Blowhorn Tells placement (data/tells.json) left its page or a Tells link lost its UTM tags.
check-tells: site-build
	python3 .github/scripts/check_tells.py $(BUILD_DIR)

## Production build, then, once params.apiReference.spec is set, fail if the API reference page drifts from its spec, drops the "Not an HTTP API" notice or mentions the private repository. Passes (and checks nothing) while the param is empty.
check-api-reference: site-build
	python3 .github/scripts/check_api_reference.py $(BUILD_DIR)

## Write the public API spec the reference page renders from a LOCAL OpenAPI file: make api-reference-export API_SPEC_SRC=path/to/openapi.yaml [API_SPEC_OUT=api/openapi.public.json]. Fetching the product schema is not wired here (docs/api-reference.md).
api-reference-export:
	@test -n "$(API_SPEC_SRC)" || { echo "Error: pass API_SPEC_SRC=path/to/openapi.yaml (a local file; nothing is fetched)."; exit 1; }
	python3 .github/scripts/openapi_export.py "$(API_SPEC_SRC)" "$(API_SPEC_OUT)"

## Production build, then fail if a page says Layer5 Cloud or Blowhorn Cloud, or names Layer5 outside the footer and the legal pages (users see Blowhorn).
check-naming: site-build
	python3 .github/scripts/check_naming.py $(BUILD_DIR)

## Build for production, then fail if /internal/ leaked into it, including the offline search index.
check-no-internal: site-build
	.github/scripts/check-no-internal.sh $(BUILD_DIR)

## Unit tests for the hero activity feed (node:test, no extra dependencies).
test-activity-feed:
	node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON --test assets/js/activity-feed.test.mjs

## Unit tests for the download page's script: the Windows waitlist form, the setup step for the visitor's system, and the release lookup.
test-download:
	node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON --test assets/js/download.test.mjs

## Unit tests for the platform-aware onboarding script on /welcome/.
test-onboarding:
	node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON --test assets/js/onboarding.test.mjs

## Unit tests for the asset catalog search and grid paging (node:test, no extra dependencies).
test-asset-catalog:
	node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON --test assets/js/asset-catalog.test.mjs

## Unit tests for the internal site's image lightbox: which clicks open it and which follow a link.
test-image-lightbox:
	node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON --test assets/js/image-lightbox.test.mjs

## Unit tests for the home platform deck: card offsets as the deck loops, drag steps, and when autoplay may run.
test-platform-deck:
	node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON --test assets/js/platform-deck.test.mjs

## Unit tests for social-proof rotation pausing while the pointer or focus is inside the carousel.
test-proof-rotation:
	node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON --test assets/js/proof-rotation.test.mjs

## Unit tests for build-windows.yml's win11 path: how the product's packaging plan splits between win11 and the signing job.
test-build-windows:
	node --test .github/scripts/build-windows/package_part.test.mjs

## Test support intake validation/forwarding and progressive contact fields.
test-support:
	node --test signup-worker/worker.test.mjs assets/js/support-form.test.mjs

## Unit tests for the resources page category filtering, aria-pressed state and hash deep-linking.
test-resources:
	node --disable-warning=MODULE_TYPELESS_PACKAGE_JSON --test assets/js/resources.test.mjs

## Test Pagefind search modal open/close, focus restoration, focus trap and asset loading.
test-pagefind-search:
	node --test assets/js/pagefind-search.test.mjs

## The check-script tests that read a workflow file, so a workflow change can break them. They run in workflow-checks.yml, with the workflow lint. Any other test_*.py in .github/scripts is a site test and runs in site.yml (a new test defaults to the site).
WORKFLOW_TESTS ?= test_cut_windows test_build_dmg test_build_windows test_windows_update_lab_workflow test_internal_catalog_mounts test_product_ci_run test_product_ci_tip test_publish_dmg_workflow test_regenerate_schemas test_release_desktop test_reuse_linux_gates test_site_preview test_sync_docs_workflow
SITE_TESTS ?= $(filter-out $(WORKFLOW_TESTS),$(sort $(basename $(notdir $(wildcard .github/scripts/test_*.py)))))

## Unit tests for the check scripts that read a workflow file (WORKFLOW_TESTS). What workflow-checks.yml runs after the lint.
test-scripts-workflows:
	PYTHONPATH=.github/scripts python3 -m unittest $(WORKFLOW_TESTS)

## The site's own tests: the other check-script tests in .github/scripts/, then the hero activity feed, download page, asset catalog, image lightbox, platform deck, internal worker, support, win11 packaging-split, resources, pagefind search and proof-rotation tests. What site.yml runs.
test-scripts-site: test-internal-worker test-activity-feed test-download test-onboarding test-asset-catalog test-image-lightbox test-platform-deck test-proof-rotation test-support test-build-windows test-resources test-pagefind-search
	PYTHONPATH=.github/scripts python3 -m unittest $(SITE_TESTS)

## Every check-script test: test-scripts-site, then test-scripts-workflows and the Cloud auth smoke driver's checks.
test-scripts: test-scripts-site test-scripts-workflows test-cloud-auth-smoke

## Mark a Copilot draft PR ready and approve pending runs for its current head. Requires GH_TOKEN, GITHUB_REPOSITORY and PR_NUMBER.
copilot-pr-handle:
	@test -n "$(PR_NUMBER)" || { echo "Error: pass PR_NUMBER=<pull request number>."; exit 1; }
	PR_NUMBER="$(PR_NUMBER)" python3 .github/scripts/copilot_pr_handler.py

## Fail if a pull request edits content/en/docs/ without a matching blowhorn PR link or the site-only label.
pr-docs-sync:
	python3 .github/scripts/check_docs_sync_pairing.py

## Fail if committed content added by a pull request contains an em dash. Use a hyphen instead.
pr-emdash:
	python3 .github/scripts/check_pr_emdash.py

## Run both pull request guards (docs-sync pairing and em dash).
pr-guards: pr-docs-sync pr-emdash

## Fail if a fleet skill is committed under .agents/skills, .claude/skills or .cursor/skills (only skills-lock.json third-party skills may be); fleet skills load from koopverse/firstmate.
check-skills:
	python3 .github/scripts/check_skills.py .

## Lint this repo's GitHub Actions workflows with actionlint.
workflow-check:
ifeq ($(ACTIONLINT),)
	@if [ ! -x "$(ACTIONLINT_DIR)/actionlint" ]; then \
		set -e; \
		os=$$(uname -s | tr '[:upper:]' '[:lower:]'); \
		arch=$$(uname -m); \
		case "$$arch" in \
			x86_64|amd64) arch=amd64 ;; \
			arm64|aarch64) arch=arm64 ;; \
			*) echo "Unsupported arch: $$arch" >&2; exit 1 ;; \
		esac; \
		case "$${os}_$${arch}" in \
			linux_amd64) sha=8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8 ;; \
			linux_arm64) sha=325e971b6ba9bfa504672e29be93c24981eeb1c07576d730e9f7c8805afff0c6 ;; \
			darwin_amd64) sha=5b44c3bc2255115c9b69e30efc0fecdf498fdb63c5d58e17084fd5f16324c644 ;; \
			darwin_arm64) sha=aba9ced2dee8d27fecca3dc7feb1a7f9a52caefa1eb46f3271ea66b6e0e6953f ;; \
			*) echo "Unsupported platform: $${os}_$${arch}" >&2; exit 1 ;; \
		esac; \
		tarball="actionlint_$(ACTIONLINT_VERSION)_$${os}_$${arch}.tar.gz"; \
		url="https://github.com/rhysd/actionlint/releases/download/v$(ACTIONLINT_VERSION)/$$tarball"; \
		mkdir -p "$(ACTIONLINT_DIR)"; \
		curl -fsSL "$$url" -o "$(ACTIONLINT_DIR)/$$tarball"; \
		if command -v sha256sum >/dev/null 2>&1; then \
			echo "$$sha  $(ACTIONLINT_DIR)/$$tarball" | sha256sum -c -; \
		else \
			echo "$$sha  $(ACTIONLINT_DIR)/$$tarball" | shasum -a 256 -c -; \
		fi; \
		tar -xzf "$(ACTIONLINT_DIR)/$$tarball" --no-same-owner -C "$(ACTIONLINT_DIR)" actionlint; \
		rm -f "$(ACTIONLINT_DIR)/$$tarball"; \
	fi
	$(ACTIONLINT_DIR)/actionlint -color $(WORKFLOWS)
else
	$(ACTIONLINT) -color $(WORKFLOWS)
endif

## Run every check: site-check, test-scripts and workflow-check.
check: check-skills site-check test-scripts workflow-check

## Run every CI check in one go: setup-ci, workflow-check, test-scripts and site-check. site.yml runs the site part, workflow-checks.yml the workflow part.
ci:
	$(MAKE) setup-ci
	$(MAKE) workflow-check
	$(MAKE) check-skills
	$(MAKE) test-scripts
	$(MAKE) site-check

## Sanity-check a local disk image before publishing: make dmg-check DMG=path/to/Blowhorn.dmg
dmg-check:
	@test -n "$(DMG)" || (echo "usage: make dmg-check DMG=path/to/file.dmg"; exit 1)
	.github/scripts/check-dmg.sh "$(DMG)"

## Download and mount a release DMG for the Cloud auth smoke (macOS): make cloud-auth-smoke-mount [RELEASE_TAG=v1.24.0]
cloud-auth-smoke-mount:
	.github/scripts/cloud-auth-smoke/mount.sh

## The Cloud auth smoke driver: a Rust crate whose rust-toolchain.toml pins its toolchain, so cargo runs from its folder.
CLOUD_AUTH_SMOKE_DIR = .github/scripts/cloud-auth-smoke
## The release binary cloud-auth-smoke-build makes, relative to CLOUD_AUTH_SMOKE_DIR.
CLOUD_AUTH_SMOKE_BIN = target/release/cloud-auth-smoke

## Build the Cloud auth smoke driver. cloud-auth-smoke.yml runs it before any step that gets the smoke secrets.
cloud-auth-smoke-build:
	cd $(CLOUD_AUTH_SMOKE_DIR) && cargo build --release --locked

## Format check, clippy and unit tests for the Cloud auth smoke driver (no network, no secrets). What workflow-checks.yml runs.
test-cloud-auth-smoke:
	@case "$$(uname -s)" in Linux|Darwin) ;; *) echo "skip test-cloud-auth-smoke: the driver uses Unix-only APIs (use WSL); workflow-checks.yml runs it"; exit 0 ;; esac; \
	if ! command -v cargo >/dev/null 2>&1; then \
	  if [ -n "$(CI)" ]; then echo "test-cloud-auth-smoke: cargo is not on PATH" >&2; exit 1; fi; \
	  echo "skip test-cloud-auth-smoke: cargo is not on PATH (workflow-checks.yml runs it)"; exit 0; \
	fi; \
	cd $(CLOUD_AUTH_SMOKE_DIR) && cargo fmt --check && cargo clippy --locked --all-targets -- -D warnings && cargo test --locked

## The last release before the cloud.blowhorn.ai default and the sign-out revoke fix:
## up to it, those two checks warn instead of failing.
CLOUD_FIXES_AFTER ?= 1.24.0
CLOUD_URL ?= https://cloud.blowhorn.ai

## Sign in to Blowhorn Cloud with a release's bundled CLI, played by the Rust driver in CLOUD_AUTH_SMOKE_DIR:
## make cloud-auth-smoke CHECK=signin|signup|default ENGINE=<.../Contents/Resources/engine>
## It runs the prebuilt binary and never cargo, which keeps builds out of the steps that get the smoke secrets.
cloud-auth-smoke:
	@test -n "$(ENGINE)" || (echo "usage: make cloud-auth-smoke CHECK=signin|signup|default ENGINE=<Blowhorn.app/Contents/Resources/engine>"; exit 1)
	@engine="$$(cd "$(ENGINE)" && pwd)" || exit 1; \
	predates=0; if [ -n "$(BLOWHORN_VERSION)" ] && \
	  [ "$$(printf '%s\n%s\n' "$(BLOWHORN_VERSION)" "$(CLOUD_FIXES_AFTER)" | sort -V | tail -1)" = "$(CLOUD_FIXES_AFTER)" ]; then predates=1; fi; \
	cd $(CLOUD_AUTH_SMOKE_DIR) || exit 1; \
	test -x $(CLOUD_AUTH_SMOKE_BIN) || { echo "cloud-auth-smoke: no driver at $(CLOUD_AUTH_SMOKE_DIR)/$(CLOUD_AUTH_SMOKE_BIN); run make cloud-auth-smoke-build first" >&2; exit 1; }; \
	if [ "$(CHECK)" = default ] && [ $$predates = 1 ]; then \
	  ./$(CLOUD_AUTH_SMOKE_BIN) default --engine "$$engine" --cloud "$(CLOUD_URL)" || \
	  echo "::warning::Blowhorn $(BLOWHORN_VERSION) predates the cloud.blowhorn.ai default; this check fails from the next release"; \
	else \
	  BLOWHORN_PREDATES_CLOUD_FIXES=$$predates ./$(CLOUD_AUTH_SMOKE_BIN) $(CHECK) --engine "$$engine" --cloud "$(CLOUD_URL)" $(if $(SIGNUP_TAG),--signup-tag $(SIGNUP_TAG)); \
	fi

## Run the private product repository's CI on a checkout of it, printing only step results,
## pass/fail counts and failing test ids (its output goes to PRODUCT_CI_LOG, never printed;
## product-ci.yml runs this).
## A failed suite's log is also encrypted with age into PRODUCT_CI_ENCRYPTED_DIR, which the
## workflow uploads (the ciphertext only; read it with product-ci-log):
## make product-ci SUITE=desktop|rust PRODUCT_DIR=<blowhorn checkout> [PRODUCT_CI_LOG=<file>]
PRODUCT_DIR ?= product
PRODUCT_CI_LOG ?= $(or $(RUNNER_TEMP),/tmp)/product-ci/$(SUITE).log
PRODUCT_CI_ENCRYPTED_DIR ?= $(or $(RUNNER_TEMP),/tmp)/product-ci-encrypted
product-ci:
	@test -n "$(SUITE)" || (echo "usage: make product-ci SUITE=desktop|rust PRODUCT_DIR=<checkout>"; exit 1)
	python3 .github/scripts/product-ci/run.py $(SUITE) --product "$(PRODUCT_DIR)" --log "$(PRODUCT_CI_LOG)" \
		--encrypted-dir "$(PRODUCT_CI_ENCRYPTED_DIR)"

## Run the fixed Windows Chrome launch fixtures, locally or in windows-product-ci.yml.
PRODUCT_CI_WINDOWS_PYTHON ?= python3
product-ci-windows-chrome-start:
	$(PRODUCT_CI_WINDOWS_PYTHON) .github/scripts/product-ci/run.py windows --chrome-start-only --product "$(PRODUCT_DIR)" \
		--log "$(or $(RUNNER_TEMP),/tmp)/product-ci/windows.log" --encrypted-dir "$(PRODUCT_CI_ENCRYPTED_DIR)"

## Download a failed Product CI suite's encrypted log and decrypt it into a new temporary directory
## outside the repository; prints the file's path, never its contents. Needs gh, age and the private key:
## make product-ci-log RUN=<run id> SUITE=desktop|rust [KEY=<age identity file>] [ATTEMPT=<n>]
CI_LOG_KEY ?= $(HOME)/.config/blowhorn/ci-log.agekey
product-ci-log:
	@test -n "$(RUN)" -a -n "$(SUITE)" || (echo "usage: make product-ci-log RUN=<run id> SUITE=desktop|rust [KEY=<age identity file>] [ATTEMPT=<n>]"; exit 1)
	@python3 .github/scripts/encrypted-log/fetch_log.py --kind product-ci --name "$(SUITE)" --run "$(RUN)" \
		--key "$(or $(KEY),$(CI_LOG_KEY))" $(if $(ATTEMPT),--attempt "$(ATTEMPT)")

## Encrypt a failed Mac build's private logs (RUNNER_TEMP/build-dmg/*.log) with age for build-dmg-mac's upload
## step, after removing every line that holds a staged signing or diagnostics secret; writes only ciphertext to
## BUILD_DMG_ENCRYPTED_DIR and prints one fixed line: make build-dmg-encrypt-log JOB=signed|adhoc
BUILD_DMG_LOG_DIR ?= $(or $(RUNNER_TEMP),/tmp)/build-dmg
BUILD_DMG_ENCRYPTED_DIR ?= $(or $(RUNNER_TEMP),/tmp)/build-dmg-encrypted
BUILD_DMG_SECRETS_ROOT ?= $(or $(RUNNER_TEMP),/tmp)
build-dmg-encrypt-log:
	@test -n "$(JOB)" || (echo "usage: make build-dmg-encrypt-log JOB=signed|adhoc"; exit 1)
	@python3 .github/scripts/build-dmg/encrypt_logs.py --job "$(JOB)" --log-dir "$(BUILD_DMG_LOG_DIR)" \
		--encrypted-dir "$(BUILD_DMG_ENCRYPTED_DIR)" --secrets-root "$(BUILD_DMG_SECRETS_ROOT)"

## Download a failed Build DMG Mac job's encrypted log and decrypt it into a new temporary directory outside the
## repository; prints the file's path, never its contents. Needs gh, age and the private key:
## make build-dmg-log RUN=<run id> JOB=signed|adhoc [KEY=<age identity file>] [ATTEMPT=<n>]
build-dmg-log:
	@test -n "$(RUN)" -a -n "$(JOB)" || (echo "usage: make build-dmg-log RUN=<run id> JOB=signed|adhoc [KEY=<age identity file>] [ATTEMPT=<n>]"; exit 1)
	@python3 .github/scripts/encrypted-log/fetch_log.py --kind build-dmg --name "$(JOB)" --run "$(RUN)" \
		--key "$(or $(KEY),$(CI_LOG_KEY))" $(if $(ATTEMPT),--attempt "$(ATTEMPT)")

## Sync the user docs and the routes registry projection (data/routes.json) from a blowhorn checkout at $(SOURCE_DIR) into $(DOCS_DIR): make docs-sync REF=<tag|branch|sha> (see docs/deploy.md).
docs-sync:
	@test -n "$(REF)" || (echo "usage: make docs-sync REF=<tag|branch|sha of blowhorn> [SOURCE_DIR=path/to/checkout]"; exit 1)
	python3 .github/scripts/sync-docs.py "$(SOURCE_DIR)" "$(DOCS_DIR)" --ref "$(REF)" --routes-data data/routes.json

## Regenerate the CLI reference pages in the $(SOURCE_DIR) checkout from its schema and parser (what sync-docs.yml runs before the sync; needs the product's pinned Rust toolchain, or typer and PyYAML for an older ref).
docs-cli-reference:
	.github/scripts/docs-cli-reference.sh "$(SOURCE_DIR)"

## Check out the docs-sync branch on the open sync PR's head, or on origin/master when none is open (what sync-docs.yml runs before the sync).
docs-sync-base:
	.github/scripts/sync-docs-base-branch.sh "$(SYNC_BRANCH)"

## Start the site checks on the docs-sync branch after a sync: gh workflow run site.yml (what sync-docs.yml runs after opening the sync PR).
docs-sync-start-checks:
	.github/scripts/sync-docs-start-checks.sh "$(SYNC_BRANCH)"

## Merge the sync pull request once its site checks pass, then start the master site run that deploys (what sync-docs.yml runs last).
docs-sync-merge:
	.github/scripts/sync-docs-merge.sh "$(SYNC_BRANCH)"

.PHONY: desktop-cut-check-draft desktop-cut-parse-tag
## Validate TAG as a desktop tag and pass the normalized tag and version to GITHUB_OUTPUT.
desktop-cut-parse-tag:
	python3 .github/scripts/release-desktop/parse_release.py --desktop-only --tag "$$TAG" --output "$$GITHUB_OUTPUT"

## Check that SITE_TAG is an existing draft in GITHUB_REPOSITORY, before the paired desktop cut.
desktop-cut-check-draft:
	python3 .github/scripts/release-desktop/require_draft.py

# publish-dmg.yml steps. Each reads its inputs from the environment, as the
# workflow sets them; see the script headers in .github/scripts/publish-dmg/.

## publish-dmg step 1: validate IN_VERSION, IN_URL, IN_ARCH, IN_DRAFT, IN_NOTES, IN_WINDOWS_RUN_ID into GITHUB_OUTPUT.
dmg-resolve:
	.github/scripts/publish-dmg/resolve.sh

## publish-dmg step 1b: with WINDOWS_RUN_ID, verify that build-windows.yml run (version, desktop-v tag commit, build and smoke, sha256, signer) and stage its installer, .sha256 and Blowhorn-Preview.cer in dist/windows/; without it, do nothing.
dmg-windows:
	python3 .github/scripts/publish-dmg/windows.py

## publish-dmg step 2b: with DMG_RUN_ID, verify that build-dmg.yml run (version, desktop-v tag commit, developer-id manifest matching the downloaded DMG, tarball sha256) and stage its CLI tarball and .sha256 in dist/cli/; without it, do nothing.
dmg-cli:
	python3 .github/scripts/publish-dmg/dmg_run.py

## publish-dmg step 2: download DMG_URL to dist/source.dmg over HTTPS (DMG_SOURCE_TOKEN only to GitHub hosts).
dmg-download:
	.github/scripts/publish-dmg/download.sh

## publish-dmg step 3: check dist/source.dmg, name it for VERSION and ARCH, write SHA256SUMS.txt.
dmg-package:
	.github/scripts/publish-dmg/package.sh

## Optional local macOS check: integrity, signature, Gatekeeper and stapled notarization of dist/*.dmg. Not a publish-dmg.yml step.
dmg-verify:
	.github/scripts/publish-dmg/verify-macos.sh

## publish-dmg step 4: create a draft GitHub Release VERSION from dist/ (never overwrites), with dist/windows/ when staged and its digests read back; when not staying a draft, wait for the CLI tarball then publish.
dmg-release:
	.github/scripts/publish-dmg/release.sh

## publish-dmg step 5: after a public release, pin data/download.json on master to VERSION (and its Windows installer when the release carries one) and start site.yml (a draft, prerelease or older version changes nothing).
dmg-pin-download:
	.github/scripts/publish-dmg/pin-download.sh

## publish-dmg step 6: after a public release, start sync-docs.yml at the product tag desktop-$(VERSION) (a draft starts nothing).
dmg-sync-docs:
	.github/scripts/publish-dmg/sync-docs.sh

# build-windows.yml's win11 path, run by hand from a machine that reaches win11 over ssh, with gh
# logged in as an administrator of this repository (see docs/distribution.md).

## Install the pinned GitHub Actions runner on win11 (W:\blowhorn-site-runner), its SHA-256 checked; once per runner version. Registers nothing.
win11-runner-setup:
	python3 .github/scripts/build-windows/win11_runner.py setup

## Build the Windows preview on win11: dispatch build-windows.yml with runner=win11 and a one-time label, start a JIT runner for that run alone on win11, then wait for the hosted signing and smoke: make win11-build REF=<product sha> VERSION=<X.Y.Z> [BRANCH=master]
win11-build:
	@test -n "$(REF)" -a -n "$(VERSION)" || (echo "usage: make win11-build REF=<product sha> VERSION=<X.Y.Z> [BRANCH=master]"; exit 1)
	python3 .github/scripts/build-windows/win11_runner.py build --ref "$(REF)" --version "$(VERSION)" $(if $(BRANCH),--branch "$(BRANCH)")

# publish-blowhorn-axi.yml steps. Each reads its inputs from the environment, as
# the workflow sets them; see the script headers in .github/scripts/publish-npm/.
# They need only bash, curl, gh, node and npm (no Go, Hugo or site dependencies).

## publish-blowhorn-axi step 1: fetch PACKAGE-VERSION.tgz from TARBALL_URL (HTTPS) or release RELEASE_TAG; TARBALL into GITHUB_ENV.
npm-fetch:
	.github/scripts/publish-npm/fetch.sh

## publish-blowhorn-axi step 2: check TARBALL's sha256 (SHA256), name, version and repository.url; refuse an already-published version.
npm-verify:
	.github/scripts/publish-npm/verify.sh

## publish-blowhorn-axi step 3: npm publish TARBALL with --provenance under DIST_TAG (default latest), over OIDC.
npm-publish:
	.github/scripts/publish-npm/publish.sh

## publish-blowhorn-axi step 4: poll npm for PACKAGE@VERSION for about 5 minutes, then warn (never fails).
npm-confirm:
	.github/scripts/publish-npm/confirm.sh

## Empty the build cache, reinstall dependencies, and run the site locally.
clean:
	npm run clean
	$(MAKE) setup
	$(MAKE) site

.PHONY: \
	check-schemas \
	check-brand-kits \
	check-naming \
	check-download-links \
	check-download-page \
	check-feeds \
	check-tips \
	check-tells \
	check-tokens \
	design-foundations \
	check-api-reference \
	api-reference-export \
	check-theme \
	check-platform-docs \
	check-action-matrix \
	check-platform-pages \
	setup \
	build \
	build-preview \
	site-preview-metadata \
	site-preview-validate \
	site-preview-prune \
	site-publish \
	build-production \
	site-build \
	site \
	serve \
	check-links \
	check-deps \
	check-go \
	help \
	setup-ci \
	validate-html \
	check-docs-headings \
	check-docs-readability \
	check-docs-strikethrough \
	check-third-party \
	check-security-headers \
	check-urls \
	site-check \
	check-no-internal \
	build-internal \
	site-internal \
	site-internal-build \
	site-internal-deploy \
	site-internal-access \
	site-internal-access-check \
	site-internal-worker-deploy \
	site-internal-verify \
	test-internal-worker \
	test-activity-feed \
	test-proof-rotation \
	test-download \
	test-onboarding \
	test-image-lightbox \
	test-resources \
	test-pagefind-search \
	preview-internal \
	check-blowhorn \
	test-scripts \
	test-scripts-site \
	test-scripts-workflows \
	copilot-pr-handle \
	pr-docs-sync \
	pr-emdash \
	pr-guards \
	workflow-check \
	check \
	ci \
	dmg-check \
	cloud-auth-smoke \
	cloud-auth-smoke-mount \
	cloud-auth-smoke-build \
	test-cloud-auth-smoke \
	product-ci \
	product-ci-windows-chrome-start \
	product-ci-log \
	build-dmg-encrypt-log \
	build-dmg-log \
	dmg-resolve \
	dmg-windows \
	dmg-download \
	dmg-cli \
	dmg-package \
	dmg-verify \
	dmg-release \
	dmg-pin-download \
	dmg-sync-docs \
	win11-runner-setup \
	win11-build \
	test-build-windows \
	npm-fetch \
	npm-verify \
	npm-publish \
	npm-confirm \
	docs-cli-reference \
	docs-sync \
	docs-sync-base \
	docs-sync-start-checks \
	docs-sync-merge \
	clean
