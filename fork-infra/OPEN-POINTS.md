# Offene Punkte — Fork-Infrastruktur (allowDelete + Editor-Feature)

Stand: PR #1 (`copilot/fork-sync-rebase` → `main`, HEAD `fd3dffd986`, 5 Commits) ist **offen** und
enthält den neuen Sync/Build (Rebase über Fork-`main`, Overlay aus Branch-Diff, Drift-Codegen,
Issue bei Konflikt). Erst nach dem Merge läuft der neue Workflow — die 3 fehlgeschlagenen Sync-Runs
(24.–26.12., schedule) liefen noch mit der alten Workflow-Version von `main` und sind obsolet.

## Setup / Inbetriebnahme

- [x] Infra auf den **Default-Branch `main` des Forks** gepusht (`05bab7171`, `7a1f8e3b7`). Geplante Workflows laufen dort.
- [x] Image-Owner in `fork-infra/docker-compose.override.yml` geprüft: `ghcr.io/davidschinkel/immich-server:fork-latest` — passt zu `github.com/davidschinkel/immich`.
- [x] Force-Push auf `main` möglich: Branch ist **nicht geschützt** (API geprüft) — Voraussetzung für den Sync-Rebase von `main`.
- [ ] **PR #1 mergen** (`fd3dffd986`) — aktiviert den neuen Sync/Build auf `main`.
- [ ] Keystore anlegen (`keytool -genkeypair ... -alias immich-fork`) + 4 Secrets im Fork setzen (Settings → Secrets → Actions): `ANDROID_KEYSTORE_B64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`. **Geprüft: aktuell keine Secrets im Repo.** Ohne Secrets schlägt der APK-Schritt im Build fehl.
- [ ] Erstlauf manuell starten: Workflow `fork-build` → "Run workflow" (`workflow_dispatch`, optional `upstream_tag`) — validiert Overlay-apply, Codegen, Tests, Image-Push, APK-Release. **Bisher 0 Build-Runs**, es existiert noch kein ghcr.io-Image und kein APK-Release.
- [ ] LXC: `docker-compose.override.yml` neben die bestehende Compose legen (z. B. `/opt/immich/`), `IMMICH_VERSION=vX.Y.Z` in `.env` setzen (ML-Image zur Upstream-Version), dann `docker compose pull && docker compose up -d`. Erst sinnvoll, sobald das erste Fork-Image auf ghcr.io liegt.
- [ ] Beide Android-Handys: Obtainium installieren, App-Quelle „GitHub Releases" des Forks, Release-Tag `apk-vX.Y.Z-fork` beobachten → Auto-Update.
- [ ] Erster produktiver Test gegen Fork-Image + APK: user2 löscht Foto von user1 (Web + App), Undo-Snackbar auf der Partner-Seite, eigenes Löschverhalten gegenprüfen. (Im lokalen Dev-Stack + Emulator bereits getestet.)

## Branches im Fork

- `main` = jeweils letzter Upstream-Release-Tag + `fork-infra/` (Workflows und Doku, **ohne** Feature-Code); wird vom Sync-Workflow auf neue Releases rebased (force-push).
- `fork/customizations` = `main` + eigene Features, aktuell `b63414f4c` (`allow partner delete` inkl. Undo-Fix); enthält nur Feature-Code, keine Infra-Dateien; wird bei jedem Sync auf den aktuellen `main` rebased.
- [x] Editor-Feature ("Edit in Google Photos", ehemals `feature/external-editor-google-photos` `83c930f0c`) ist in `fork/customizations` integriert (`2e3ca737c` + Test-Fixes `8beadd635`, inkl. Undo-Fix) — der Build nimmt es automatisch über das Overlay mit. Der alte Feature-Branch `feature/external-editor-google-photos` wurde gelöscht.
- [ ] Editor-Feature produktiv testen (Emulator: ACTION_EDIT → Google Photos; eigenes Gerät: Galerie-Kopie + `edit_external_*` Toasts).

## Laufender Betrieb

- [ ] Sync-Workflow beobachten (täglich 06:00 UTC, nur bei neuem stabilen Release-Tag; Marker-Tags `fork-sync/<tag>` verhindern Doppel-Sync, alte Marker werden gepraint). Nach PR-Merge erster Lauf mit neuem Workflow beobachten. Schlägt ein Rebase fehl → automatisches Issue.
- [ ] Bei Rebase-Konflikt: `fork/customizations` manuell auf aktuellen `main` rebasen; danach `mise //mobile:codegen:drift:migration` + `mise //mobile:codegen:drift:schema` und Migrationstest (`mise //mobile:test -- test/drift/main/migration_test.dart`).
- [ ] Drift-Schema-Versionen bei echten Schemaänderungen fortlaufend vergeben und Snapshot neu erzeugen; keine künstlich hohe Versionsnummer verwenden.
- [x] Build-Workflow erzeugt das Overlay direkt aus `main..fork/customizations` (generierte Pfade exkludiert, werden per Codegen neu erzeugt); keine Patch-Datei manuell pflegen.
- [ ] Fork abschaffen, sobald `allowDelete` in `upstream/main` auftaucht (grep im Sync-Workflow signalisiert das; aktuell noch nicht drin): Fork löschen, LXC wieder auf offizielles Image (`IMMICH_VERSION` + kein Override), Obtainium auf offiziellen Immich-Release umstellen.

## Feature-Branch / Upstream

- [ ] `fork/customizations` **nicht** zu immich-app/immich pushen — Sharing ist feature-freeze (Bugfixes only, Issue immich-app/immich#12614). MR wurde bereits abgelehnt.
- [ ] Offene Testlücken: keine e2e-/Mobile-Unit-Tests für die Features (Server-Unit- und Medium-Tests laufen grün). Editor-Feature im Emulator manuell getestet (ACTION_EDIT → Google Photos PhotoEditorActivity öffnet; Write-Grant auf MediaStore-URI kann auf API-30-Emulator einen System-Dialog zeigen — auf echten Geräten mit eigenem MediaStore-Eintrag nicht).

## Betrieb/Stack (zur Erinnerung)

- CI läuft auf GitHub Actions (public fork gratis; private 2000 Min/Monat — reicht). Kein selbst gehosteter Runner nötig.
- Nur **ein** eigenes Image: `immich-server` (enthält Web-UI mit Patch). ML/Postgres/Redis bleiben offiziell.
- Alternative ohne ghcr.io: Image direkt im LXC bauen (Push-Step im Workflow weglassen).
