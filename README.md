# Hermes for Docker

Unofficial container image for [Hermes](https://github.com/Olivierleone/Hermes), a self-hosted
comic and manga server (CBZ/CBR). It contains the unmodified upstream source.
GitHub Actions checks daily for a new upstream version, builds it and publishes it only after the
smoke test passes. `version.env` shows the current version.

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

## Deutsch

Inoffizielles Container-Image für Hermes (Comic- und Manga-Server für CBZ/CBR) mit unverändertem
Originalcode. Datenordner anlegen, `docker-compose.yml` mit `NAS_IP`, `COMICS_DIR` und
`ADMIN_PASSWORD` (mindestens 12 Zeichen) starten, `http://NAS_IP:8100` öffnen, als `admin`
anmelden und in den Einstellungen bei der vorhandenen Bibliothek „Comics“ den Pfad `/comics` eintragen. Neue Versionen
baut GitHub täglich automatisch; zum Aktualisieren das Image neu laden und den Stack neu starten. Nur im
Heimnetz verwenden und den Port nie im Router freigeben.

## License

The files in this repository and Hermes itself are MIT licensed. Hermes: Copyright (c) 2026
Olivier Leone; its license is included in the image.
