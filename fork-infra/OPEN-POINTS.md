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

- `main` = upstream + `fork-infra/` (Workflows, Patch, Doku) — **ohne** Feature-Code, damit der Patch in CI sauber auf `upstream/main` applied.
- `feature/partner-delete-permission` = allowDelete-Feature (Server/Web/Mobile) + Infra-Commit.
- `feature/external-editor-google-photos` = "Edit in Google Photos" in der Mobile-App (eigener Branch, baut auf dem Feature-Branch auf). **Noch nicht im Build-Workflow verdrahtet** — siehe nächster Punkt.
- [ ] Editor-Feature in den Fork-Build aufnehmen: entweder eigenen Workflow-Tag/Parameter für den Branch, oder Branch in `feature/partner-delete-permission` mergen, sobald das Feature produktiv laufen soll. Patch `allow-delete.patch` dann entsprechend neu erzeugen (und ggf. zweiter Patch fürs Editor-Feature).

## Laufender Betrieb

- [ ] Bei jeder Änderung am Feature-Code **vor dem Push** den Patch neu erzeugen:
  `git add -N .; git diff --text $(git merge-base main HEAD) -- . ':(exclude)open-api' ':(exclude)packages/sdk' ':(exclude)mobile/generated' ':(exclude)mobile/lib/generated' ':(exclude)server/src/queries' ':(exclude)server/dist' ':(exclude)fork-infra' > fork-infra/allow-delete.patch; git reset -q`
- [ ] Sync-Workflow beobachten: schlägt `git apply` fehl → Konflikt mit Upstream (Alarm, Patch manuell rebasen).
- [ ] Fork abschaffen, sobald `allowDelete` in `upstream/main` auftaucht (grep im Sync-Workflow signalisiert das): Fork löschen, LXC wieder auf offizielles Image (`IMMICH_VERSION` + kein Override), Obtainium auf offiziellen Immich-Release umstellen.

## Feature-Branch / Upstream

- [ ] `feature/partner-delete-permission` **nicht** zu immich-app/immich pushen — Sharing ist feature-freeze (Bugfixes only, Issue immich-app/immich#12614). MR wurde bereits abgelehnt.
- [ ] Offene Testlücken: keine e2e-/Mobile-Unit-Tests für die Features (Server-Unit- und Medium-Tests laufen grün). Editor-Feature im Emulator manuell getestet (ACTION_EDIT → Google Photos PhotoEditorActivity öffnet; Write-Grant auf MediaStore-URI kann auf API-30-Emulator einen System-Dialog zeigen — auf echten Geräten mit eigenem MediaStore-Eintrag nicht).

## Betrieb/Stack (zur Erinnerung)

- CI läuft auf GitHub Actions (public fork gratis; private 2000 Min/Monat — reicht). Kein selbst gehosteter Runner nötig.
- Nur **ein** eigenes Image: `immich-server` (enthält Web-UI mit Patch). ML/Postgres/Redis bleiben offiziell.
- Alternative ohne ghcr.io: Image direkt im LXC bauen (Push-Step im Workflow weglassen).
