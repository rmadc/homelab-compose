set -eu
export CADDY_FOLDER="$PWD/octopi/gateway/caddy"
caddy validate --adapter caddyfile --config octopi/gateway/caddy/Caddyfile
