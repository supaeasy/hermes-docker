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

## Cover recognition and multiverse pages (optional)

Both need a comic catalog, which you build once from the Grand Comics Database:

1. Download the SQLite dump from https://www.comics.org/download/ (free account).
2. Run [`gcd-to-hermes.py`](https://github.com/supaeasy/Hermes/blob/main/tools/gcd-to-hermes.py):
   `python gcd-to-hermes.py current.zip hermes-metadata.db` (about 10 GB of free space needed).
3. Copy `hermes-metadata.db` into the data folder and enable the commented lines in
   `docker-compose.yml`. `GCD_USERNAME` and `GCD_PASSWORD` are your comics.org login; without them
   only 30 requests per hour are allowed.

Details: [Cover recognition](https://github.com/supaeasy/Hermes/blob/main/docs/COVER-RECOGNITION.md).

## Reading orders (optional)

`READING_LISTS: "1"` downloads the community project
[CBL-ReadingLists](https://github.com/DieselTech/CBL-ReadingLists) into the data folder and refreshes
it monthly when the container starts.

## Deutsch

Container-Image für einen Hermes-Fork (Comic- und Manga-Server für CBZ/CBR/PDF) mit Cover-Erkennung für
deutsche und englische Comics. Datenordner anlegen, `docker-compose.yml` mit `NAS_IP`, `COMICS_DIR` und
`ADMIN_PASSWORD` (mindestens 12 Zeichen) starten, `http://NAS_IP:8100` öffnen, als `admin`
anmelden und in den Einstellungen bei der vorhandenen Bibliothek „Comics“ den Pfad `/comics` eintragen. Neue Versionen
baut GitHub täglich automatisch; zum Aktualisieren das Image neu laden und den Stack neu starten. Nur im
Heimnetz verwenden und den Port nie im Router freigeben.

## License

The files in this repository and Hermes itself are MIT licensed. Hermes: Copyright (c) 2026
Olivier Leone; its license is included in the image.
