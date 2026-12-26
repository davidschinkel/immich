# Fork-Infrastruktur: allowDelete-Feature auf Immich-Upstream-Releases

Ziel: Der Feature-Branch wird automatisch auf den aktuellen Immich-Upstream rebased und auf neue
Immich-Releases angewendet, getestet und als Server-Image + Android-APK gebaut. Sobald Upstream das Feature
selbst umsetzt (erkennbar an `allowDelete` in `upstream/main`), kann der Fork abgeschafft werden.

## Dateien

- `fork/customizations` — maßgeblicher Sammel-Branch für alle eigenen Fork-Features als normale
  Git-Commits; aktuell enthält er `allow partner delete`. Der Branch enthält **nur Feature-Code**
  (keine `fork-infra/`- oder Workflow-Dateien — die leben nur auf `main`).
- `../.github/workflows/fork-sync-upstream.yml` — täglich: prüft, ob ein neues stabiles Upstream-Release
  verfügbar ist; nur dann wird zuerst der Fork-`main` auf den Release-Tag rebased (`main` =
  Release + `fork-infra/`, force-push — Branch-Protection auf `main` muss force-push erlauben) und
  danach `fork/customizations` auf diesen `main` (damit ist `main..fork/customizations` exakt der
  Feature-Teil). Anschließend Drift-Codegen (`codegen:drift:migration` + `codegen:drift:schema`)
  und Migrationstest, regenerierte Mobile-Artefakte committen, beide Branches pushen. Bereits
  synchronisierte Releases werden übersprungen (Marker-Tags `fork-sync/<tag>`, alte Marker werden
  automatisch pruned). `workflow_dispatch` kann jederzeit manuell mit optionalem Release-Tag
  gestartet werden. Schlägt ein Rebase fehl, stoppt der Lauf und legt automatisch ein Issue an;
  die Konflikte müssen manuell gelöst werden.
- `../.github/workflows/fork-build.yml` — startet nach erfolgreichem Release-Sync automatisch oder
  manuell per `workflow_dispatch`: neues Upstream-Tag `vX.Y.Z` nehmen,
  den Diff `main..fork/customizations` darauf anwenden (generierte Pfade wie
  `open-api/immich-openapi-specs.json`, `packages/sdk`, `mobile/generated`, `mobile/lib/generated`,
  `mobile/drift_schemas`, `server/src/queries` werden ausgenommen und below per Codegen neu erzeugt),
  Codegen + Tests ausführen, dann Server-Image nach ghcr.io pushen
  und signierte APK als GitHub-Release veröffentlichen (Obtainium verteilt sie auf den Handys)
- `docker-compose.override.yml` — Image-Override für den LXC (siehe unten)

## Setup (einmalig)

1. Diesen Ordner + die beiden Workflow-Dateien auf den **Default-Branch des Forks** committen
   (geplante Workflows laufen immer vom Default-Branch). Der Sync-Workflow rebased `main` auf neue
   Upstream-Releases und den bereits existierenden Branch `fork/customizations` auf `main`; er legt
   keinen Branch neu an. Branch-Protection auf `main` muss force-push erlauben (oder deaktiviert sein).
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
braucht ca. 20–40 Minuten; Builds laufen nur nach einem neuen Release-Sync oder manuell.

Optional kann ein Self-Hosted-Runner im LXC laufen (spart Wartezeit und ghcr-Speicher), ist aber
nicht nötig. ghcr.io: bei öffentlichem Fork sind öffentliche Pakete gratis; alte
`*-fork`-Tags regelmäßig löschen (nur `fork-latest` behalten), damit der Speicherplatz reicht.

## Schemaänderungen und Upstream-Konflikte

Drift- und Server-Migrationen bleiben normale, geordnete Migrationen. Bei einem Konflikt mit einer
Upstream-Migration muss der Feature-Branch manuell auf die aktuelle Schema-Version angepasst werden:
die Drift-Version regulär fortzählen, `mise //mobile:codegen:drift:migration` und
`mise //mobile:codegen:drift:schema` ausführen und den Migrationstest bestehen lassen. Keine
reservierte Fantasieversion wie `999` verwenden. Der tägliche Sync kann nur konfliktfreie Rebases
automatisieren; er stoppt bewusst, wenn Upstream dieselben Schema- oder Quellcodebereiche geändert
hat, und meldet das als GitHub-Issue.

## Docker-Images: was wird wirklich gebraucht?

Nur **ein** eigenes Image: `immich-server` (enthält Server + Web-UI, daher ist der Web-Patch
automatisch inklusive). `immich-machine-learning` und `postgres`/`redis` bleiben die offiziellen
Images. Wer ghcr.io vermeiden will, baut das Server-Image stattdessen direkt im LXC
(`git clone` des Forks, Branch `fork/customizations`, Codegen via mise,
`docker compose build` mit build-Kontext) — dann im Build-Workflow nur den Image-Push-Schritt
weglassen; Tests + APK kommen weiterhin aus CI.

## Fork abschaffen

Sobald der Sync-Workflow meldet, dass `upstream/main` `allowDelete` enthält (oder der Patch
nicht mehr cleanly appliziert, weil Upstream das Sharing umgebaut hat): Branch löschen,
`docker-compose.override.yml` im LXC entfernen, `IMMICH_VERSION=release` in der `.env`,
`docker compose pull && up -d`, in Obtainium auf die offizielle App umstellen — fertig.
