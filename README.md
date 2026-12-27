# Hermes for Docker

Container image for [this Hermes fork](https://github.com/supaeasy/Hermes), a self-hosted comic and
manga server (CBZ/CBR/PDF) with cover recognition for German and English comics, timelines and story
arcs. The original project is [Olivierleone/Hermes](https://github.com/Olivierleone/Hermes). GitHub
Actions checks daily for a new version of the fork, builds it and publishes it only after the smoke
test passes. `version.env` shows the current version, the
[release notes](https://github.com/supaeasy/Hermes/releases) what is new.

*[Deutsch: siehe unten.](#deutsch)*

1. Create a data folder, e.g. `/volume2/docker/hermes`.
2. Deploy `docker-compose.yml` (e.g. as a Portainer stack) with these variables:

   | Variable | Example |
   |---|---|
   | `NAS_IP` | `192.168.1.10` |
   | `COMICS_DIR` | `/volume1/comics` (mounted read-only) |
   | `ADMIN_PASSWORD` | at least 12 characters, only used on the first start |
   | `DATA_DIR` | only if the data folder is not `/volume2/docker/hermes` |

3. Open `http://NAS_IP:8100`, sign in as `admin`, then set the path of the existing library
   "Comics" to `/comics` in the settings and scan it.

- **LAN only.** Plain HTTP does not encrypt passwords; never forward this port.
- **HTTPS:** put a reverse proxy in front and set `HERMES_PUBLIC_ORIGIN` in `docker-compose.yml` to its
  exact address, e.g. `https://comics.example.com`. You can then only sign in at this address. With an
  `http://` address it only accepts private IP addresses ("Private network access required").
- **Reachable from the internet:** only through the HTTPS reverse proxy, never with port 8100. Set
  `HERMES_ADMIN_HOME_ONLY: "1"`, so that administrators have their rights only in the home network, and
  create reader accounts for use on the road. The proxy must send `X-Forwarded-For`. Details:
  [Authentication](https://github.com/supaeasy/Hermes/blob/main/docs/AUTHENTICATION.md#reachable-from-the-internet).
- **Files not readable?** Set `PUID`/`PGID` to a user who may read the comics.
- **Update:** re-pull the image and redeploy the stack. Before the first start of a new version the
  database is copied to `backups/` in the data folder (last three are kept).
- **Go back:** stop the container, move `hermes.db`, `hermes.db-wal` and `hermes.db-shm` away, copy
  the files from the backup into the data folder and set the image tag to the old version, e.g.
  `hermes:0.21.0`.

## Optional features

**Databases.** Settings → Databases in Hermes downloads and updates the comic catalog (Grand Comics
Database, English and German comics) and the reading lists
([CBL-ReadingLists](https://github.com/DieselTech/CBL-ReadingLists)). They fill metadata, universes,
reading orders and timelines and are stored in the data folder (about 500 MB). Hermes restarts by
itself after a download.

**Cover recognition.** To identify comics by their cover, download the comic catalog and enable the
commented lines in `docker-compose.yml`. `GCD_USERNAME` and `GCD_PASSWORD` are your comics.org login
(free account); without them only 30 requests per hour are allowed. Details:
[Cover recognition](https://github.com/supaeasy/Hermes/blob/main/docs/COVER-RECOGNITION.md).

**Story arcs.** They come from [Metron](https://metron.cloud/) (free account), as do teams and many
summaries. This needs cover recognition and these lines under `environment`:

```yaml
      HERMES_METRON_ENABLED: "1"
      HERMES_METRON_API_TOKEN: ${METRON_API_TOKEN}
```

**Organizing.** To let Hermes sort identified comics into `Library/` and keep the originals in
`processed/`, set `HERMES_ORGANIZE: "1"` and remove `:ro` from the comics volume. Details:
[Organizing](https://github.com/supaeasy/Hermes/blob/main/docs/ORGANIZING.md).

**Deleting comics.** Administrators can delete a comic from its menu, and single versions when an issue
has several files. This also needs the comics volume without `:ro`.

## Deutsch

Container-Image für einen [Hermes-Fork](https://github.com/supaeasy/Hermes) (Comic- und Manga-Server für
CBZ/CBR/PDF) mit deutscher Oberfläche, Cover-Erkennung für deutsche und englische Comics, Zeitleisten und
Handlungsbögen. Neue Versionen baut GitHub täglich automatisch.

1. Datenordner anlegen, z. B. `/volume2/docker/hermes`.
2. `docker-compose.yml` starten (z. B. als Stack in Portainer) mit `NAS_IP`, `COMICS_DIR` und
   `ADMIN_PASSWORD` (mindestens 12 Zeichen). Liegt der Datenordner woanders, zusätzlich `DATA_DIR` setzen.
3. `http://NAS_IP:8100` öffnen, als `admin` anmelden und in den Einstellungen bei der vorhandenen
   Bibliothek „Comics“ den Pfad `/comics` eintragen und scannen.

- **Nur im Heimnetz:** `http://` verschlüsselt keine Passwörter, den Port nie im Router freigeben.
- **HTTPS:** Einen Reverse-Proxy davorsetzen und `HERMES_PUBLIC_ORIGIN` auf dessen genaue Adresse setzen,
  z. B. `https://comics.example.com`. Die Anmeldung geht dann nur noch unter dieser Adresse.
- **Aus dem Internet erreichbar:** Nur über den HTTPS-Reverse-Proxy, nie über Port 8100. Mit
  `HERMES_ADMIN_HOME_ONLY: "1"` haben Administratoren ihre Rechte nur im Heimnetz, für unterwegs legst du
  Leser-Konten an. Der Proxy muss `X-Forwarded-For` mitschicken.
- **Aktualisieren:** Image neu laden und den Stack neu starten. Die Datenbank wird vorher nach `backups/`
  im Datenordner gesichert.
- **Zurück zur alten Version:** Container stoppen, `hermes.db`, `hermes.db-wal` und `hermes.db-shm`
  wegräumen, die Sicherung in den Datenordner kopieren und die alte Version eintragen, z. B. `hermes:0.21.0`.

Optional:

- **Comic-Katalog und Leselisten** lädt Hermes unter Einstellungen → Datenbanken (rund 500 MB).
- **Cover-Erkennung:** Katalog laden und die auskommentierten Zeilen in `docker-compose.yml` einschalten.
  `GCD_USERNAME` und `GCD_PASSWORD` sind die kostenlose Anmeldung bei comics.org.
- **Handlungsbögen** kommen von [Metron](https://metron.cloud/): Cover-Erkennung einschalten und
  `HERMES_METRON_ENABLED: "1"` und `HERMES_METRON_API_TOKEN` ergänzen.
- **Einsortieren:** Mit `HERMES_ORGANIZE: "1"` und dem Comic-Ordner ohne `:ro` sortiert Hermes erkannte
  Comics nach `Library/` und legt die Originale in `processed/` ab.
- **Comics löschen** (im Menü eines Comics, bei doppelten Heften je Version): Auch dafür muss der Comic-Ordner ohne `:ro` eingebunden sein.

## License

The files in this repository and Hermes itself are MIT licensed. Hermes: Copyright (c) 2026
Olivier Leone; its license is included in the image.
