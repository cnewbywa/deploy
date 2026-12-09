#!/usr/bin/env bash
# Tests init-env.sh on a throwaway implementation folder, with a stand-in for the identity repository.
set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failures=0

check() { # <description> <command...>
  local what=$1
  shift
  if "$@"; then echo "ok   $what"; else
    echo "FAIL $what"
    failures=$((failures + 1))
  fi
}
once() { [[ $(grep -c "^$1=." "$env") -eq 1 ]]; }

# The layout the script expects: this repository and identity next to each other.
mkdir -p "$tmp/deploy/scripts" "$tmp/deploy/impl"
cp "$root/scripts/init-env.sh" "$tmp/deploy/scripts/"
env="$tmp/deploy/impl/.env"

check "without identity next to it, it says so" bash -c 'out=$("$0" impl 2>&1); [[ $? -ne 0 && $out == *"clone the identity repository"* ]]' "$tmp/deploy/scripts/init-env.sh"

mkdir -p "$tmp/identity/scripts"
cat >"$tmp/identity/scripts/init-env.sh" <<'SH'
#!/usr/bin/env bash
printf 'BFF_CLIENT_SECRET=from-identity\nCERT_ID=cert-1\n' >"$(dirname "$0")/../.env"
SH

check "a first run" "$tmp/deploy/scripts/init-env.sh" impl
check "makes a secret" once POSTGRES_PASSWORD
check "takes the BFF's client secret from identity" grep -qx 'BFF_CLIENT_SECRET=from-identity' "$env"
check "takes the certificate id from identity" grep -qx 'CERT_ID=cert-1' "$env"

first=$(<"$env")
check "a second run" "$tmp/deploy/scripts/init-env.sh" impl
check "changes nothing" [ "$(sort "$env")" = "$(sort <<<"$first")" ]

printf 'BFF_CLIENT_SECRET=from-identity\nCERT_ID=cert-2\n' >"$tmp/identity/.env"
cat >"$tmp/identity/scripts/init-env.sh" <<'SH'
#!/usr/bin/env bash
SH
check "a renewed certificate reaches the app" bash -c '"$0" impl && grep -qx "CERT_ID=cert-2" "$1" && [[ $(grep -c "^CERT_ID=" "$1") -eq 1 ]]' \
  "$tmp/deploy/scripts/init-env.sh" "$env"

# An empty value counts as missing, and a last line without a newline stays a line of its own.
printf 'POSTGRES_PASSWORD=\nOWN=kept' >"$env"
check "a run over an edited file" "$tmp/deploy/scripts/init-env.sh" impl
check "fills the empty secret" once POSTGRES_PASSWORD
check "keeps what was there" grep -qx 'OWN=kept' "$env"
check "leaves nothing temporary" [ ! -e "$env.new" ]

[[ $failures -eq 0 ]] || { echo "$failures failed" >&2; exit 1; }
