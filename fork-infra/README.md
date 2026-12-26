# Fork infrastructure: custom features on top of Immich upstream releases

Goal: the feature branch is automatically rebased onto the current Immich upstream, applied to new
Immich releases, tested, and built as a server image + Android APK. Once upstream implements the
feature itself (detectable via `allowDelete` in `upstream/main`), the fork can be retired.

## Files

- `fork/customizations` — the canonical collection branch for all fork features as normal
  git commits; currently contains `allow partner delete`. The branch contains **only feature code**
  (no `fork-infra/` or workflow files — those live only on `main`).
- `../.github/workflows/fork-sync-upstream.yml` — daily: checks whether a new stable upstream release
  is available; only then is the fork `main` rebased onto the release tag first (`main` =
  release + `fork-infra/`, force-push — branch protection on `main` must allow force-push) and
  `fork/customizations` onto that `main` (so `main..fork/customizations` is exactly the feature part).
  Afterwards Drift codegen (`codegen:drift:migration` + `codegen:drift:schema`) and the migration test run,
  regenerated mobile artifacts are committed, and both branches are pushed. Already synced releases are
  skipped (marker tags `fork-sync/<tag>`; old markers are pruned automatically). `workflow_dispatch`
  can be started manually at any time with an optional release tag. If a rebase fails, the run stops and
  automatically creates an issue; the conflicts must be resolved manually.
- `../.github/workflows/fork-build.yml` — starts automatically after a successful release sync or
  manually via `workflow_dispatch`: takes a new upstream tag `vX.Y.Z`,
  applies the diff `main..fork/customizations` onto it (generated paths such as
  `open-api/immich-openapi-specs.json`, `packages/sdk`, `mobile/generated`, `mobile/lib/generated`,
  `mobile/drift_schemas`, `server/src/queries` are excluded and regenerated via codegen below),
  runs codegen + tests, then pushes the server image to ghcr.io
  and publishes the signed APK as a GitHub release (Obtainium distributes it to the phones)
- `docker-compose.override.yml` — image override for the LXC (see below)

## Setup (one-time)

1. Commit this folder + the two workflow files to the **default branch of the fork**
   (scheduled workflows always run from the default branch). The sync workflow rebases `main` onto new
   upstream releases and the already existing branch `fork/customizations` onto `main`; it does not create
   any branch. Branch protection on `main` must allow force-push (or be disabled).
2. Create secrets in the fork under Settings → Secrets and variables → Actions: `ANDROID_KEYSTORE_B64`
   (base64 of the keystore), `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`.
   `GITHUB_TOKEN` is enough for the ghcr.io push (`packages: write` is set in the workflow).
3. Create the keystore locally once:
   `keytool -genkeypair -v -keystore upload-keystore.jks -alias immich-fork -keyalg RSA -keysize 2048 -validity 10000`
   and enter `base64 -w0 upload-keystore.jks` as a secret.
4. On the LXC (tteck installer, compose e.g. in `/opt/immich`): place this
   `docker-compose.override.yml` as `/opt/immich/docker-compose.override.yml`
   (adjust the GitHub username in the image URL) and set `IMMICH_VERSION=vX.Y.Z`
   in `.env` so the ML image matches the upstream version. Then `docker compose pull && docker compose up -d`.
5. Install Obtainium on both Android phones, app source "GitHub Releases" of the fork,
   watch release tag `apk-vX.Y.Z-fork` → updates are automatic.

## Where do tests/pipelines run?

On GitHub Actions (GitHub's own runners) — nothing is self-hosted. Public fork:
completely free. Private fork: 2,000 minutes/month free; one build (server image + APK + tests)
takes about 20–40 minutes; builds only run after a new release sync or manually.

Optionally a self-hosted runner can run in the LXC (saves waiting time and ghcr storage), but it is
not necessary. ghcr.io: with a public fork, public packages are free; regularly delete old
`*-fork` tags (keep only `fork-latest`) so storage stays within limits.

## Schema changes and upstream conflicts

Drift and server migrations remain normal, ordered migrations. On a conflict with an
upstream migration, the feature branch must be manually adjusted to the current schema version:
count the Drift version up normally, run `mise //mobile:codegen:drift:migration` and
`mise //mobile:codegen:drift:schema`, and pass the migration test. Do not use a reserved fantasy
version like `999`. The daily sync can only automate conflict-free rebases; it deliberately stops
when upstream has changed the same schema or source areas, and reports that as a GitHub issue.

## Docker images: what is actually needed?

Only **one** custom image: `immich-server` (contains server + web UI, so the web patch is
automatically included). `immich-machine-learning` and `postgres`/`redis` remain the official
images. To avoid ghcr.io, build the server image directly in the LXC instead
(`git clone` of the fork, branch `fork/customizations`, codegen via mise,
`docker compose build` with build context) — then just remove the image-push step from the build
workflow; tests + APK still come from CI.

## Retiring the fork

Once the sync workflow reports that `upstream/main` contains `allowDelete` (or the overlay no longer
applies cleanly because upstream reworked sharing): delete the branch, remove
`docker-compose.override.yml` from the LXC, set `IMMICH_VERSION=release` in `.env`,
`docker compose pull && up -d`, switch Obtainium to the official app — done.
