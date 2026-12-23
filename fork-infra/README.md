# Fork-Infrastruktur: allowDelete-Feature auf Immich-Upstream-Releases

Ziel: Der Feature-Patch (`allow-delete.patch`) wird automatisch auf neue Immich-Releases
angewendet, getestet und als Server-Image + Android-APK gebaut. Sobald Upstream das Feature
selbst umsetzt (erkennbar an `allowDelete` in `upstream/main`), kann der Fork abgeschafft werden.

## Dateien

- `allow-delete.patch` — Feature-Diff (nur handgeschriebener Code; generierter Code wie
  `open-api/`, `packages/sdk/`, `mobile/generated/`, `server/src/queries/` wird im Build
  per `mise //:open-api` / `mise //server:sql` neu erzeugt)
- `../.github/workflows/fork-sync-upstream.yml` — täglich: patch auf `upstream/main` re-applizieren
  und Branch `feature/partner-delete-permission` neu pushen. Schlägt `git apply` fehl, schlägt der
  Lauf fehl → Konflikt-Alarm (Upstream hat dieselben Stellen angefasst).
- `../.github/workflows/fork-build.yml` — wöchentlich / manuell: neues Upstream-Tag `vX.Y.Z` nehmen,
  Patch anwenden, Codegen + Server-Unit-Tests + Web-Check, dann Server-Image nach ghcr.io pushen
  und signierte APK als GitHub-Release veröffentlichen (Obtainium verteilt sie auf den Handys)
- `docker-compose.override.yml` — Image-Override für den LXC (siehe unten)

## Setup (einmalig)

1. Diesen Ordner + die beiden Workflow-Dateien auf den **Default-Branch des Forks** committen
   (geplante Workflows laufen immer vom Default-Branch). Branch `feature/partner-delete-permission`
   wird vom Sync-Workflow automatisch gepflegt.
2. Im Fork unter Settings → Secrets anlegen: `ANDROID_KEYSTORE_B64` (base64 des Keystores),
   `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`. `GITHUB_TOKEN` reicht
   für den ghcr.io-Push (packages: write ist im Workflow gesetzt).
3. Keystore lokal einmal anlegen:
   `keytool -genkeypair -v -keystore upload-keystore.jks -alias immich-fork -keyalg RSA -keysize 2048 -validity 10000`
   und `base64 -w0 upload-keystore.jks` als Secret eintragen.
4. Auf dem LXC (tteck-Installer, Compose liegt z. B. in `/opt/immich`): diese
   `docker-compose.override.yml` als `/opt/immich/docker-compose.override.yml` ablegen
   (GitHub-Usernamen in der Image-URL anpassen) und in der `.env` `IMMICH_VERSION=vX.Y.Z`
   setzen, damit das ML-Image zur Upstream-Version passt. Danach `docker compose pull && docker compose up -d`.
5. Auf beiden Android-Handys Obtainium installieren, App-Quelle „GitHub Releases" des Forks,
   Release-Tag `apk-vX.Y.Z-fork` beobachten → Updates automatisch.

## Wo laufen Tests/Pipelines?

Auf GitHub Actions (GitHubs eigene Runner) — es wird nichts selbst gehostet. Öffentlicher Fork:
komplett gratis. Privater Fork: 2.000 Minuten/Monat gratis, ein Build (Server-Image + APK + Tests)
braucht ca. 20–40 Minuten, bei wöchentlichem Lauf deutlich innerhalb des Freikontingents.

Optional kann ein Self-Hosted-Runner im LXC laufen (spart Wartezeit und ghcr-Speicher), ist aber
nicht nötig. ghcr.io: bei öffentlichem Fork sind öffentliche Pakete gratis; alte
`*-fork`-Tags regelmäßig löschen (nur `fork-latest` behalten), damit der Speicherplatz reicht.

## Docker-Images: was wird wirklich gebraucht?

Nur **ein** eigenes Image: `immich-server` (enthält Server + Web-UI, daher ist der Web-Patch
automatisch inklusive). `immich-machine-learning` und `postgres`/`redis` bleiben die offiziellen
Images. Wer ghcr.io vermeiden will, baut das Server-Image stattdessen direkt im LXC
(`git clone` des Forks, Branch `feature/partner-delete-permission`, Codegen via mise,
`docker compose build` mit build-Kontext) — dann im Build-Workflow nur den Image-Push-Schritt
weglassen; Tests + APK kommen weiterhin aus CI.

## Fork abschaffen

Sobald der Sync-Workflow meldet, dass `upstream/main` `allowDelete` enthält (oder der Patch
nicht mehr cleanly appliziert, weil Upstream das Sharing umgebaut hat): Branch löschen,
`docker-compose.override.yml` im LXC entfernen, `IMMICH_VERSION=release` in der `.env`,
`docker compose pull && up -d`, in Obtainium auf die offizielle App umstellen — fertig.
