#!/usr/bin/env bash
# Starts the image like the NAS stack does and reads one page of a test comic.
set -euo pipefail
image=$1
base=http://127.0.0.1:8100
work=$(mktemp -d)
mkdir "$work/data" "$work/comics"
trap 'docker logs hermes-test 2>&1 | tail -40; docker rm -f hermes-test >/dev/null' EXIT

python3 - "$work" <<'PY'
import struct, sys, zipfile, zlib
def chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
def png(v):
    raw = b"".join(b"\0" + bytes([v, 80, 160]) * 200 for _ in range(300))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 200, 300, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))
work = sys.argv[1]
with zipfile.ZipFile(f"{work}/comics/Test Comic 001.cbz", "w") as z:
    for i in range(3):
        z.writestr(f"{i+1:03}.png", png(i * 60))
open(f"{work}/page1.png", "wb").write(png(0))
# The font is not embedded, so the page stays blank unless the image has fonts.
text = b"BT /F1 90 Tf 20 100 Td (PDF) Tj ET"
open(f"{work}/comics/Test PDF 002.pdf", "wb").write(
    b"%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n"
    b"2 0 obj<</Type/Pages/Count 1/Kids[3 0 R]>>endobj\n"
    b"3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 300]/Contents 4 0 R"
    b"/Resources<</Font<</F1 5 0 R>>>>>>endobj\n"
    b"4 0 obj<</Length " + str(len(text)).encode() + b">>stream\n" + text + b"\nendstream endobj\n"
    b"5 0 obj<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>endobj\n"
    b"trailer<</Root 1 0 R>>\n%%EOF\n")
PY

# Quotes and backslashes must survive the JSON conversion.
export ADMIN_PASSWORD='Te"st\pass $word 123'
docker run -d --name hermes-test -p 127.0.0.1:8100:8100 \
  --security-opt no-new-privileges:true \
  -e HERMES_PUBLIC_ORIGIN=$base -e ADMIN_USER=tester -e ADMIN_PASSWORD \
  -e EXTRA_GROUPS=101 -e HERMES_GITHUB_TOKEN \
  -v "$work/data:/data" -v "$work/comics:/comics:ro" "$image"

wait_healthy() {
  for _ in $(seq 60); do
    [ "$(docker inspect -f '{{.State.Health.Status}}' hermes-test)" = healthy ] && return
    sleep 2
  done
  echo "container did not become healthy"; exit 1
}
login() {
  csrf=$(jq -nc '{username: "tester", password: env.ADMIN_PASSWORD}' |
    curl -fsS -c "$work/cookies" -H "Origin: $base" -H 'Content-Type: application/json' \
      --data-binary @- $base/api/auth/login | jq -er .csrf)
}
send() {
  curl -fsS -b "$work/cookies" -H "Origin: $base" -H "X-Hermes-CSRF: $csrf" \
    -H 'Content-Type: application/json' -X "$@"
}

wait_healthy
curl -fsS $base/ | grep -qi '<div id="root"'
[ "$(curl -s -o /dev/null -w '%{http_code}' $base/api/books)" = 401 ]
[ "$(docker exec hermes-test stat -c %u /proc/1)" = 1026 ]
login
# A fresh database contains one library without a folder.
lib=default
send PUT -d '{"name":"Comics","rootPath":"/comics","type":"comics"}' $base/api/libraries/$lib; echo
send POST "$base/api/libraries/$lib/scan"; echo
book_id() {
  curl -fsS -b "$work/cookies" "$base/api/books?libraryId=$lib" |
    jq -er --arg format "$1" '.books[] | select(.format == $format).id'
}
book=$(book_id cbz)
curl -fsS -b "$work/cookies" "$base/api/books/$book/page/1" -o "$work/out.png"
cmp "$work/out.png" "$work/page1.png"
curl -fsS -b "$work/cookies" "$base/api/books/$(book_id pdf)/page/1" -o "$work/pdf.jpg"
file "$work/pdf.jpg" | tee /dev/stderr | grep -q '2000x3000'
# The text leaves dark pixels.
dark=$(docker exec -i hermes-test djpeg -grayscale -pnm < "$work/pdf.jpg" | tail -c +16 | LC_ALL=C tr -d '\200-\377' | wc -c)
[ "$dark" -gt 10000 ]

# Accounts must survive an update, and the database must be saved before it.
docker exec hermes-test sh -c 'echo 0.0.0 > /data/.version'
docker restart -t 70 hermes-test >/dev/null
wait_healthy
login
docker exec hermes-test sh -c 'ls /data/backups/*/hermes.db'
[ "$(docker exec hermes-test stat -c %a /data/rar-index)" = 700 ]
docker exec hermes-test tesseract --list-langs | grep -qx deu

# Downloading the reading lists must restart Hermes inside the same container.
started=$(docker inspect -f '{{.State.StartedAt}}' hermes-test)
send POST $base/api/databases/update; echo
for _ in $(seq 60); do
  sleep 2
  curl -s -b "$work/cookies" $base/api/databases |
    jq -e '.working == false and .error == "" and any(.databases[]; .id == "lists" and .installed != "")' &&
    docker logs hermes-test 2>&1 | grep -q 'External catalog synchronization' && break
done
docker logs hermes-test 2>&1 | grep 'Hermes restarts with new databases'
[ "$(docker inspect -f '{{.State.StartedAt}}' hermes-test)" = "$started" ]
[ "$(docker exec hermes-test find /data/reading-lists -name '*.cbl' | wc -l)" -gt 1000 ]
wait_healthy
echo "smoke test passed"
