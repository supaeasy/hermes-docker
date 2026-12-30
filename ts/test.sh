#!/usr/bin/env bash
# Usage: test.sh real | own
set -euo pipefail
cd "$(dirname "$0")"
HOST_IP=$(hostname -I | awk '{print $1}')
export HOST_IP KEY=
trap 'docker logs hermes-tailscale 2>&1 | tail -40; docker logs headscale 2>&1 | tail -15; docker logs hermes 2>&1 | tail -20' ERR
mkdir -p data comics

if [ "$1" = real ]; then
  echo "== as on the NAS, real Tailscale, not signed in"
  docker compose -f compose.yml up -d
  for _ in $(seq 40); do docker logs hermes-tailscale 2>&1 | grep -q 'login.tailscale.com/a/' && break; sleep 2; done
  docker logs hermes-tailscale 2>&1 | grep -B2 'login.tailscale.com/a/' | sed 's#/a/.*#/a/(hidden)#'
  docker exec hermes-tailscale cat /config/serve.json
  sleep 65
  echo "restarts after more than a minute (want 0): $(docker inspect -f '{{.RestartCount}}' hermes-tailscale)"
  exit
fi

echo "== own test network"
curl -fsSL https://raw.githubusercontent.com/juanfont/headscale/v0.29.9/config-example.yaml |
  sed -E "s#^server_url:.*#server_url: http://$HOST_IP:8080#; s#^listen_addr:.*#listen_addr: 0.0.0.0:8080#; s#base_domain:.*#base_domain: tail.test#" > hs.yaml
docker run -d --name headscale -p 8080:8080 -v "$PWD/hs.yaml:/etc/headscale/config.yaml:ro" -v hs:/var/lib/headscale headscale/headscale:0.29.9 serve
sleep 6
hs() { docker exec headscale headscale "$@"; }
key() {
  hs users create "$1" >&2
  id=$(hs users list -o json | jq -r ".[] | select(.name==\"$1\").id")
  hs preauthkeys create -u "$id" -o json | jq -r .key
}
KEY=$(key owner)
GUEST=$(key guest)
export KEY
docker compose -f compose.yml -f headscale.yml up -d
docker run -d --name guest -p 127.0.0.1:1055:1055 -e TS_AUTHKEY="$GUEST" -e TS_HOSTNAME=guest \
  -e TS_EXTRA_ARGS="--login-server=http://$HOST_IP:8080" -e TS_OUTBOUND_HTTP_PROXY_LISTEN=:1055 tailscale/tailscale:latest
ip=
for _ in $(seq 40); do
  ip=$(docker exec guest tailscale --socket=/tmp/tailscaled.sock status --json 2>/dev/null |
    jq -r '.Peer[]? | select(.HostName=="hermes").TailscaleIPs[0]' || true)
  [ -n "$ip" ] && break
  sleep 2
done
echo "device: $ip"
sleep 5

g() { curl -s -m 15 -x http://127.0.0.1:1055 "$@"; }
code() { g -o /dev/null -w '%{http_code}' "$@" || true; }
login() {
  code -H 'Content-Type: application/json' -H "Origin: $1" "${@:3}" \
    -d "{\"username\":\"$2\",\"password\":\"synthetic-password\"}" "http://hermes.tail.test/api/auth/login"
}
home() {
  curl -s -H 'X-Forwarded-For: 192.168.1.5' -H 'Content-Type: application/json' -H 'Origin: https://home.test' "$@"
}
echo "health: $(g "http://hermes.tail.test/api/health")"
echo "owner through the guest address (want 401): $(login https://hermes.tail.test owner)"
echo "owner, home origin and made-up headers (want 401): $(login https://home.test owner -H 'Tailscale-User-Login;' -H 'X-Forwarded-For: 192.168.1.5')"
echo "foreign origin (want 403): $(login https://evil.test owner)"
home -D head -d '{"username":"owner","password":"synthetic-password"}' -w ' owner at home (want 200): %{http_code}\n' -o me.json "http://$HOST_IP:8100/api/auth/login"
token=$(sed -nE 's/^Set-Cookie: __Host-hermes=([^;]+).*/\1/Ip' head)
home -H "Cookie: __Host-hermes=$token" -H "X-Hermes-CSRF: $(jq -r .csrf me.json)" -o /dev/null \
  -d '{"username":"friend","password":"synthetic-password","role":"reader"}' -w ' create reader: %{http_code}\n' "http://$HOST_IP:8100/api/admin/users"
echo "reader through the guest address (want 200): $(login https://hermes.tail.test friend)"
for port in 8100 443 22 5000 9002; do
  echo "port $port on the device (want 000 or 502): $(code "http://$ip:$port/")"
done
echo "== after a restart"
docker restart hermes-tailscale >/dev/null
sleep 12
echo "health: $(g "http://hermes.tail.test/api/health")"
docker logs hermes 2>&1 | grep -i refused || true
