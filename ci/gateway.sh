set -eu
export CADDY_FOLDER="$PWD/octopi/gateway/caddy"
caddy validate --adapter caddyfile --config octopi/gateway/caddy/Caddyfile
export CADDY_FOLDER="$PWD/inteli7/gateway/caddy"
caddy validate --adapter caddyfile --config inteli7/gateway/caddy/Caddyfile
