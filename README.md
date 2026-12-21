# Hermes for Docker

Container image for [this Hermes fork](https://github.com/supaeasy/Hermes), a self-hosted comic and
manga server (CBZ/CBR/PDF) with cover recognition for German and English comics. The original project is
[Olivierleone/Hermes](https://github.com/Olivierleone/Hermes). GitHub Actions checks daily for a new
version of the fork, builds it and publishes it only after the smoke test passes. `version.env`
shows the current version.

*Deutsch: siehe unten.*

1. Create a data folder, e.g. `/volume2/docker/hermes`.
2. Deploy `docker-compose.yml` (e.g. as a Portainer stack) with these variables:

   | Variable | Example |
   |---|---|
   | `NAS_IP` | `192.168.1.10` |
   | `COMICS_DIR` | `/volume1/comics` (mounted read-only) |
   | `ADMIN_PASSWORD` | at least 12 characters, only used on the first start |

3. Open `http://NAS_IP:8100`, sign in as `admin`, then set the path of the existing library
   "Comics" to `/comics` in the settings and scan it.

- **LAN only.** Plain HTTP does not encrypt passwords; never forward this port. For HTTPS, put a
  reverse proxy in front and set `HERMES_PUBLIC_ORIGIN` to the exact `https://` address.
- **Files not readable?** Set `PUID`/`PGID` to a user who may read the comics.
- **Update:** re-pull the image and redeploy the stack. Before the first start of a new version the
  database is copied to `backups/` in the data folder (last three are kept).
- **Go back:** stop the container, move `hermes.db`, `hermes.db-wal` and `hermes.db-shm` away, copy
  the files from the backup into the data folder and set the image tag to the old version, e.g.
  `hermes:0.6.0`.

## Databases (optional)

Settings → Databases in Hermes downloads and updates the comic catalog (Grand Comics Database, English
and German comics) and the reading lists ([CBL-ReadingLists](https://github.com/DieselTech/CBL-ReadingLists)).
They fill metadata, universes, reading orders and timelines and are stored in the data folder (about
600 MB). Hermes restarts by itself after a download.

To identify comics by their cover, also enable the commented lines in `docker-compose.yml`.
`GCD_USERNAME` and `GCD_PASSWORD` are your comics.org login (free account); without them only 30
requests per hour are allowed. Details:
[Cover recognition](https://github.com/supaeasy/Hermes/blob/main/docs/COVER-RECOGNITION.md).

To let Hermes sort identified comics into `Library/` and keep the originals in `processed/`, set
`HERMES_ORGANIZE: "1"` and remove `:ro` from the comics volume. Details:
[Organizing](https://github.com/supaeasy/Hermes/blob/main/docs/ORGANIZING.md).

## Deutsch

Container-Image für einen Hermes-Fork (Comic- und Manga-Server für CBZ/CBR/PDF) mit Cover-Erkennung für
deutsche und englische Comics. Datenordner anlegen, `docker-compose.yml` mit `NAS_IP`, `COMICS_DIR` und
`ADMIN_PASSWORD` (mindestens 12 Zeichen) starten, `http://NAS_IP:8100` öffnen, als `admin`
anmelden und in den Einstellungen bei der vorhandenen Bibliothek „Comics“ den Pfad `/comics` eintragen. Comic-Katalog und Leselisten
lädt Hermes unter Settings → Databases. Neue Versionen baut GitHub täglich automatisch; zum Aktualisieren das Image neu laden und den Stack neu starten. Nur im
Heimnetz verwenden und den Port nie im Router freigeben.
Mit `HERMES_ORGANIZE: "1"` und dem Comic-Ordner ohne `:ro` sortiert Hermes erkannte Comics nach `Library/`
und legt die Originale in `processed/` ab.

## License

The files in this repository and Hermes itself are MIT licensed. Hermes: Copyright (c) 2026
Olivier Leone; its license is included in the image.
