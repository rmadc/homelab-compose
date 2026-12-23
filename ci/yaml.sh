set -eu
git ls-files -z -- "*.yaml" "*.yml" | xargs -0 yamllint -d "{extends: relaxed, rules: {line-length: disable}}"
