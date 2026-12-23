# Offene Punkte — Fork-Infrastruktur allowDelete

Stand: infra committed, noch **nicht** auf den Fork gepusht. Reihenfolge der Erledigung von oben nach unten.

## Setup / Inbetriebnahme

- [ ] Infra auf den **Default-Branch des Forks** pushen (`.github/workflows/fork-*.yml` + `fork-infra/`) — nur dort laufen geplante Workflows. Lokal liegen sie auf `feature/partner-delete-permission`.
- [ ] Image-Owner in `fork-infra/docker-compose.override.yml` prüfen/anpassen (`ghcr.io/<github-owner>/immich-server:fork-latest`).
- [ ] Keystore anlegen (`keytool -genkeypair ... -alias immich-fork`) + 4 Secrets im Fork setzen: `ANDROID_KEYSTORE_B64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`.
- [ ] Erstlauf manuell starten: Workflow `fork-build.yml` → `workflow_dispatch` mit `upstream_tag` (z. B. aktuelles Release) — validiert Patch-apply, Tests, Image-Push, APK-Release.
- [ ] LXC: `docker-compose.override.yml` neben die bestehende Compose legen (z. B. `/opt/immich/`), `IMMICH_VERSION=vX.Y.Z` in `.env` setzen (ML-Image), dann `docker compose pull && docker compose up -d`.
- [ ] Beide Android-Handys: Obtainium installieren, App auf GitHub-Release `apk-<tag>-fork` zeigen lassen (Auto-Update).
- [ ] Erster produktiver Test: user2 löscht Foto von user1 (Web + APK), eigener Papierkorb-Verhalten gegenprüfen.

## Laufender Betrieb

- [ ] Bei jeder Änderung am Feature-Code **vor dem Push** den Patch neu erzeugen:
  `git add -N .; git diff --text $(git merge-base main HEAD) -- . ':(exclude)open-api' ':(exclude)packages/sdk' ':(exclude)mobile/generated' ':(exclude)mobile/lib/generated' ':(exclude)server/src/queries' ':(exclude)server/dist' ':(exclude)fork-infra' > fork-infra/allow-delete.patch; git reset -q`
- [ ] Sync-Workflow beobachten: schlägt `git apply` fehl → Konflikt mit Upstream (Alarm, Patch manuell rebasen).
- [ ] Fork abschaffen, sobald `allowDelete` in `upstream/main` auftaucht (grep im Sync-Workflow signalisiert das): Fork löschen, LXC wieder auf offizielles Image (`IMMICH_VERSION` + kein Override), Obtainium auf offiziellen Immich-Release umstellen.

## Feature-Branch / Upstream

- [ ] `feature/partner-delete-permission` **nicht** zu immich-app/immich pushen — Sharing ist feature-freeze (Bugfixes only, Issue immich-app/immich#12614). MR wurde bereits abgelehnt.
- [ ] Offene Testlücken im Feature selbst: keine e2e-Tests, keine Mobile-Unit-Tests für das neue Code (Server-Unit- und Medium-Tests laufen grün).

## Betrieb/Stack (zur Erinnerung)

- CI läuft auf GitHub Actions (public fork gratis; private 2000 Min/Monat — reicht). Kein selbst gehosteter Runner nötig.
- Nur **ein** eigenes Image: `immich-server` (enthält Web-UI mit Patch). ML/Postgres/Redis bleiben offiziell.
- Alternative ohne ghcr.io: Image direkt im LXC bauen (Push-Step im Workflow weglassen).
