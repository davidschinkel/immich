# Offene Punkte — Fork-Infrastruktur (allowDelete + Editor-Feature)

Stand: Infra ist auf dem **Default-Branch `main` des Forks** gepusht (`05bab7171`),
Feature-Branches liegen ebenfalls auf dem Fork. Erledigte Punkte abgehakt.

## Setup / Inbetriebnahme

- [x] Infra auf den **Default-Branch des Forks** pushen (`.github/workflows/fork-*.yml` + `fork-infra/`) — erledigt: `git push origin fork-infra:main` (`05bab7171` auf `main` von `davidschinkel/immich`). Geplante Workflows laufen dort.
- [x] Image-Owner in `fork-infra/docker-compose.override.yml` geprüft: `ghcr.io/davidschinkel/immich-server:fork-latest` — passt zu `github.com/davidschinkel/immich`.
- [ ] Keystore anlegen (`keytool -genkeypair ... -alias immich-fork`) + 4 Secrets im Fork setzen (Settings → Secrets → Actions): `ANDROID_KEYSTORE_B64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`.
- [ ] Erstlauf manuell starten: Workflow `fork-build.yml` → "Run workflow" (`workflow_dispatch`) mit `upstream_tag` (z. B. aktuelles Release) — validiert Patch-apply, Tests, Image-Push, APK-Release.
- [ ] LXC: `docker-compose.override.yml` neben die bestehende Compose legen (z. B. `/opt/immich/`), `IMMICH_VERSION=vX.Y.Z` in `.env` setzen (ML-Image), dann `docker compose pull && docker compose up -d`.
- [ ] Beide Android-Handys: Obtainium installieren, App auf GitHub-Release `apk-<tag>-fork` zeigen lassen (Auto-Update).
- [ ] Erster produktiver Test: user2 löscht Foto von user1 (Web + APK), eigener Papierkorb-Verhalten gegenprüfen.

## Branches im Fork

- `main` = jeweils letzter Upstream-Release-Tag + `fork-infra/` (Workflows und Doku, **ohne** Feature-Code); wird vom Sync-Workflow auf neue Releases rebased (force-push — Branch-Protection auf `main` muss force-push erlauben).
- `fork/customizations` = `main` + eigene Features (Server/Web/Mobile), aktuell inklusive `allow partner delete`; enthält nur Feature-Code, keine Infra-Dateien; wird bei jedem Sync auf den aktuellen `main` rebased.
- `feature/external-editor-google-photos` = "Edit in Google Photos" in der Mobile-App (separater Feature-Branch). **Noch nicht im Build-Workflow enthalten** — bei Bedarf erst auf `fork/customizations` rebasen/mergen.
- [ ] Editor-Feature in den Fork-Build aufnehmen, sobald es produktiv laufen soll: Änderungen in `feature/external-editor-google-photos` auf `fork/customizations` rebasen und integrieren.

## Laufender Betrieb

- [ ] Sync-Workflow beobachten: er prüft täglich neue Releases, synced aber nur neue Release-Tags; dabei rebased er zuerst `main` auf den Release-Tag, dann `fork/customizations` auf `main`; manuell lässt er sich jederzeit starten. Schlägt ein Rebase fehl, legt der Workflow automatisch ein Issue an. Bei Rebase-Konflikten `fork/customizations` manuell auf den aktuellen `main` rebasen; danach Drift-Codegen (`mise //mobile:codegen:drift:migration` + `mise //mobile:codegen:drift:schema`) und Migrationstest ausführen.
- [ ] Drift-Schema-Versionen bei echten Schemaänderungen fortlaufend vergeben und Snapshot neu erzeugen; keine künstlich hohe Versionsnummer verwenden.
- [ ] Der Build-Workflow erzeugt den Feature-Diff direkt aus `fork/customizations`; keine Patch-Datei manuell pflegen.
- [ ] Fork abschaffen, sobald `allowDelete` in `upstream/main` auftaucht (grep im Sync-Workflow signalisiert das): Fork löschen, LXC wieder auf offizielles Image (`IMMICH_VERSION` + kein Override), Obtainium auf offiziellen Immich-Release umstellen.

## Feature-Branch / Upstream

- [ ] `fork/customizations` **nicht** zu immich-app/immich pushen — Sharing ist feature-freeze (Bugfixes only, Issue immich-app/immich#12614). MR wurde bereits abgelehnt.
- [ ] Offene Testlücken: keine e2e-/Mobile-Unit-Tests für die Features (Server-Unit- und Medium-Tests laufen grün). Editor-Feature im Emulator manuell getestet (ACTION_EDIT → Google Photos PhotoEditorActivity öffnet; Write-Grant auf MediaStore-URI kann auf API-30-Emulator einen System-Dialog zeigen — auf echten Geräten mit eigenem MediaStore-Eintrag nicht).

## Betrieb/Stack (zur Erinnerung)

- CI läuft auf GitHub Actions (public fork gratis; private 2000 Min/Monat — reicht). Kein selbst gehosteter Runner nötig.
- Nur **ein** eigenes Image: `immich-server` (enthält Web-UI mit Patch). ML/Postgres/Redis bleiben offiziell.
- Alternative ohne ghcr.io: Image direkt im LXC bauen (Push-Step im Workflow weglassen).
