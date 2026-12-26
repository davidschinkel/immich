# Offene Punkte — Fork-Infrastruktur (aktuell zu tun)

Erledigte Punkte (Infra auf `main`, Branch-Protection geprüft, Secrets gesetzt, Editor-Feature in
`fork/customizations` integriert, alter Editor-Branch gelöscht) wurden aus dieser Datei entfernt.
PR #1 (`copilot/fork-sync-rebase` → `main`, HEAD `d5fad0920`) enthält den neuen Sync/Build.

## Jetzt zu tun (Reihenfolge)

1. [ ] **PR #1 mergen** — aktiviert den neuen Sync/Build auf `main`.
2. [ ] **Ersten `fork-build` manuell starten** (Actions → fork-build → Run workflow, optional `upstream_tag`): validiert Overlay-apply, Codegen, Tests, Image-Push nach ghcr.io, signierte APK als GitHub-Release. Secrets (`ANDROID_KEYSTORE_B64/ALIAS/KEY_PASSWORD/STORE_PASSWORD`) sind gesetzt — verifizieren mit `gh secret list`.
3. [ ] **LXC**: `fork-infra/docker-compose.override.yml` neben die Compose legen (z. B. `/opt/immich/`), `IMMICH_VERSION=vX.Y.Z` (zum Release-Tag passend) in `.env`, dann `docker compose pull && docker compose up -d`.
4. [ ] **Obtainium** auf beiden Android-Handys: Quelle = GitHub-Releases des Forks, Tag `apk-vX.Y.Z-fork` beobachten.
5. [ ] **Produktiver Test** gegen Fork-Image + APK: user2 löscht Foto von user1 (Web + App), Undo-Snackbar auf der Partner-Seite, eigenes Löschverhalten; Editor-Feature auf echtem Gerät (Galerie-Kopie, `ACTION_EDIT` → Google Photos, Toasts).

## Laufend / dauerhaft

- [ ] Sync beobachten (täglich 06:00 UTC, nur bei neuem stabilen Release-Tag). Schlägt ein Rebase fehl → Issue; dann `fork/customizations` manuell auf `main` rebasen, `mise //mobile:codegen:drift:migration` + `codegen:drift:schema` + Migrationstest (`mise //mobile:test -- test/drift/main/migration_test.dart`).
- [ ] `fork/customizations` **nie** zu immich-app/immich pushen — Sharing ist feature-freeze (immich-app/immich#12614).
- [ ] Fork abschaffen, sobald `allowDelete` in `upstream/main` auftaucht (grep im Sync signalisiert; aktuell noch nicht drin): LXC auf offizielles Image, Obtainium auf offiziellen Release.
- [ ] Testlücken: keine e2e-/Mobile-Unit-Tests für die Features (Server-Unit-/Medium-Tests grün).

## Branch-Topologie (Referenz)

- `main` = letzter Upstream-Release-Tag + `fork-infra/`, wird vom Sync pro Release force-pushed (Branch ungeschützt).
- `fork/customizations` = `main` + Feature-Code (allowDelete inkl. Undo, Edit in Google Photos); Overlay fürs Build = `main..fork/customizations` ohne generierte Pfade.
