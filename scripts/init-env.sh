#!/usr/bin/env bash
# Creates <implementation>/.env with random local-only secrets when it does not exist.
# usage: init-env.sh <implementation>   (the file is gitignored; existing values are kept)
set -euo pipefail

impl=${1:?usage: init-env.sh <implementation>}
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/$impl"
file="$dir/.env"
[[ -d $dir ]] || { echo "no such implementation: $impl" >&2; exit 1; }

secret() { head -c 24 /dev/urandom | base64 | tr -d '/+=\n' | head -c 32; }

umask 077
touch "$file"
chmod 600 "$file"
[[ ! -s $file || -z $(tail -c1 "$file") ]] || echo >> "$file" # end the last line
for name in POSTGRES_PASSWORD KEYCLOAK_DB_PASSWORD ACCOUNT_DB_PASSWORD KEYCLOAK_ADMIN_PASSWORD VALKEY_PASSWORD BFF_CLIENT_SECRET; do
  sed -i "/^$name=$/d" "$file" # an empty value counts as missing
  grep -q "^$name=." "$file" || echo "$name=$(secret)" >> "$file"
done

"$(dirname "${BASH_SOURCE[0]}")/init-certs.sh" "$impl"
