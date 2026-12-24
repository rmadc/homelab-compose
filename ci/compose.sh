set -eu
# Structure only: values and env files exist only where a stack is deployed.
git ls-files -- "*compose.yaml" "*generate-indexer-certs.yml" | while read -r file; do
  echo "$file"
  docker compose -f "$file" config --quiet --no-interpolate --no-env-resolution --no-path-resolution
done
