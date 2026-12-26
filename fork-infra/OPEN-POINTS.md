# Open points — fork infrastructure (currently to do)

Completed points (infra pushed to `main`, branch protection checked, secrets set, editor feature merged
into `fork/customizations`, old editor branch deleted, PR #1 merged as `bb52b0bff`) have been removed
from this file.

## To do now (in order)

1. [x] **Merge PR #1** — new sync/build active on `main`.
2. [ ] **Start the first `fork-build` manually** (Actions → fork-build → Run workflow): builds `fork/customizations` directly, pushes the image to ghcr.io (`<date>-<sha>-fork` + `fork-latest`), signed APK as GitHub release `apk-<date>-<sha>-fork`. Secrets (`ANDROID_KEYSTORE_B64/ALIAS/KEY_PASSWORD/STORE_PASSWORD`) are set — verify with `gh secret list`.
3. [ ] **LXC**: place `fork-infra/docker-compose.override.yml` next to the compose file (e.g. `/opt/immich/`), set `IMMICH_VERSION` in `.env` to the nearest upstream release tag of the built base (named in the APK release title) or `release`, then `docker compose pull && docker compose up -d`.
4. [ ] **Obtainium** on both Android phones: source = GitHub releases of the fork, always track the newest `apk-*-fork` release.
5. [ ] **Productive test** against fork image + APK: user2 deletes a photo of user1 (web + app), undo snackbar on the partner page, own delete behavior; editor feature on a real device (gallery copy, `ACTION_EDIT` → Google Photos, toasts).

## Ongoing / permanent

- [ ] Watch the sync workflow (daily 06:00 UTC, on new `upstream/main` commits). If a rebase fails → issue; then rebase `fork/customizations` onto `main` manually, run `mise //mobile:codegen:drift:migration` + `codegen:drift:schema` + migration test (`mise //mobile:test -- test/drift/main/migration_test.dart`).
- [ ] **Never** push `fork/customizations` to immich-app/immich — sharing is feature-frozen (immich-app/immich#12614).
- [ ] Retire the fork once `allowDelete` appears in `upstream/main` (the sync grep signals it; not there yet): LXC back to the official image, Obtainium to the official release.
- [ ] Test gaps: no e2e / mobile unit tests for the features (server unit/medium tests are green).

## Branch topology (reference)

- `main` = `upstream/main` + `fork-infra/`, force-pushed by the sync (branch unprotected).
- `fork/customizations` = `main` + feature code (allowDelete incl. undo, Edit in Google Photos); the build checks out this branch directly.
