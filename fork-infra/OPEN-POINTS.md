# Open points — fork infrastructure (currently to do)

Completed points (infra pushed to `main`, branch protection checked, secrets set, editor feature merged
into `fork/customizations`, old editor branch deleted) have been removed from this file.
PR #1 (`copilot/fork-sync-rebase` → `main`, HEAD `74e02aad9`) contains the new sync/build.

## To do now (in order)

1. [ ] **Merge PR #1** — activates the new sync/build on `main`.
2. [ ] **Start the first `fork-build` manually** (Actions → fork-build → Run workflow, optional `upstream_tag`): validates overlay apply, codegen, tests, image push to ghcr.io, signed APK as GitHub release. Secrets (`ANDROID_KEYSTORE_B64/ALIAS/KEY_PASSWORD/STORE_PASSWORD`) are set — verify with `gh secret list`.
3. [ ] **LXC**: place `fork-infra/docker-compose.override.yml` next to the compose file (e.g. `/opt/immich/`), set `IMMICH_VERSION=vX.Y.Z` (matching the release tag) in `.env`, then `docker compose pull && docker compose up -d`.
4. [ ] **Obtainium** on both Android phones: source = GitHub releases of the fork, watch tag `apk-vX.Y.Z-fork`.
5. [ ] **Productive test** against fork image + APK: user2 deletes a photo of user1 (web + app), undo snackbar on the partner page, own delete behavior; editor feature on a real device (gallery copy, `ACTION_EDIT` → Google Photos, toasts).

## Ongoing / permanent

- [ ] Watch the sync workflow (daily 06:00 UTC, only on new stable release tags). If a rebase fails → issue; then rebase `fork/customizations` onto `main` manually, run `mise //mobile:codegen:drift:migration` + `codegen:drift:schema` + migration test (`mise //mobile:test -- test/drift/main/migration_test.dart`).
- [ ] **Never** push `fork/customizations` to immich-app/immich — sharing is feature-frozen (immich-app/immich#12614).
- [ ] Retire the fork once `allowDelete` appears in `upstream/main` (the sync grep signals it; not there yet): LXC back to the official image, Obtainium to the official release.
- [ ] Test gaps: no e2e / mobile unit tests for the features (server unit/medium tests are green).

## Branch topology (reference)

- `main` = latest upstream release tag + `fork-infra/`, force-pushed by the sync per release (branch unprotected).
- `fork/customizations` = `main` + feature code (allowDelete incl. undo, Edit in Google Photos); build overlay = `main..fork/customizations` minus generated paths.
