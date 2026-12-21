#!/bin/sh
# Prepares /data, creates the administrator on first start and runs Hermes
# as an unprivileged user.
set -eu

PUID="${PUID:-1026}"
PGID="${PGID:-100}"
EXTRA_GROUPS="${EXTRA_GROUPS:-}"
DB=/data/hermes.db

fail() { echo "hermes-docker: $*" >&2; exit 1; }

as_user() {
  setpriv --reuid "$PUID" --regid "$PGID" \
    --groups "$PGID${EXTRA_GROUPS:+,$EXTRA_GROUPS}" "$@"
}

case "${HERMES_PUBLIC_ORIGIN:-}" in
  http://*) export HERMES_PRIVATE_HTTP=1 ;;
  https://*) unset HERMES_PRIVATE_HTTP ;;
  *) fail "set HERMES_PUBLIC_ORIGIN to the address in your browser, e.g. http://192.168.1.10:8100" ;;
esac

chmod 750 /data
mkdir -p /data/cache /data/artwork /data/rar-index /data/secrets
# Hermes refuses an archive index that others can read.
chmod 700 /data/secrets /data/rar-index
# Updates may change the database, so keep a copy of the last three versions.
previous=$(cat /data/.version 2>/dev/null || true)
if [ -e "$DB" ] && [ "$previous" != "$HERMES_VERSION" ]; then
  backup="/data/backups/$(date +%Y%m%d-%H%M%S)-before-$HERMES_VERSION"
  mkdir -p "$backup"
  cp -p "$DB" "$backup/"
  [ ! -e "$DB-wal" ] || cp -p "$DB-wal" "$backup/"
  echo "hermes-docker: ${previous:-unknown} -> $HERMES_VERSION, database saved in $backup"
  ls -1d /data/backups/*-before-* | sort -r | tail -n +4 | while read -r old; do rm -rf "$old"; done
fi
echo "$HERMES_VERSION" > /data/.version

# Community reading lists, refreshed at most once a month. They carry no
# license, so they are fetched from their source instead of being bundled.
if [ "${READING_LISTS:-}" = 1 ]; then
  lists=/data/reading-lists
  if [ -z "$(find "$lists" -maxdepth 0 -mtime -30 2>/dev/null)" ]; then
    rm -rf "$lists.new"
    mkdir -p "$lists.new"
    if wget -qO- https://codeload.github.com/DieselTech/CBL-ReadingLists/tar.gz/HEAD |
         tar xz -C "$lists.new" --strip-components 1 &&
       [ -n "$(find "$lists.new" -name '*.cbl' | head -1)" ]; then
      rm -rf "$lists"
      mv "$lists.new" "$lists"
      touch "$lists"
      echo "hermes-docker: $(find "$lists" -name '*.cbl' | wc -l) reading lists installed"
    else
      rm -rf "$lists.new"
      echo "hermes-docker: WARNING: reading lists could not be downloaded" >&2
    fi
  fi
  [ ! -d "$lists" ] || export HERMES_CATALOG_DIR="$lists"
fi

find /data \( ! -user "$PUID" -o ! -group "$PGID" \) -exec chown -h "$PUID:$PGID" {} +

as_user ls /comics >/dev/null 2>&1 ||
  echo "hermes-docker: WARNING: user $PUID:$PGID cannot read /comics, check PUID/PGID and folder permissions" >&2

if [ ! -e /data/.admin-created ]; then
  [ -n "${ADMIN_PASSWORD:-}" ] || fail "first start: set ADMIN_PASSWORD (at least 12 characters)"
  export ADMIN_USER="${ADMIN_USER:-admin}" ADMIN_PASSWORD
  if out=$(jq -nc '{username: env.ADMIN_USER, password: env.ADMIN_PASSWORD}' |
           as_user hermes-admin setup "$DB" 2>&1); then
    echo "hermes-docker: administrator '$ADMIN_USER' created"
  else
    case "$out" in
      *"already completed"*) ;;
      *) fail "$out" ;;
    esac
  fi
  as_user touch /data/.admin-created
fi
unset ADMIN_PASSWORD

exec setpriv --reuid "$PUID" --regid "$PGID" \
  --groups "$PGID${EXTRA_GROUPS:+,$EXTRA_GROUPS}" hermes-library "$DB"
