#!/usr/bin/env bash
# Creates <implementation>/.env with random local-only secrets when it does not exist.
# usage: init-env.sh <implementation>   (the file is gitignored; existing values are kept)
#
# What the app shares with the identity platform (the BFF's client secret, the certificate) is read
# from the identity repository next to this one, whose own setup runs first.
set -euo pipefail

impl=${1:?usage: init-env.sh <implementation>}
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/$impl"
file="$dir/.env"
identity="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/identity"
[[ -d $dir ]] || { echo "no such implementation: $impl" >&2; exit 1; }
[[ -f $identity/scripts/init-env.sh ]] ||
  { echo "clone the identity repository next to this one and pull its newest version" >&2; exit 1; }

secret() { head -c 24 /dev/urandom | base64 | tr -d '/+=\n' | head -c 32; }

# No "sed -i": GNU and BSD (macOS) take it differently.
drop_line() { # <pattern>
  grep -v "$1" "$file" >"$file.new" || [[ $? -eq 1 ]] # 1: no line is left
  cat "$file.new" >"$file" && rm "$file.new"
}

umask 077
touch "$file"
chmod 600 "$file"
[[ ! -s $file || -z $(tail -c1 "$file") ]] || echo >> "$file" # end the last line
for name in POSTGRES_PASSWORD ACCOUNT_DB_PASSWORD VALKEY_PASSWORD; do
  drop_line "^$name=$" # an empty value counts as missing
  grep -q "^$name=." "$file" || echo "$name=$(secret)" >> "$file"
done

bash "$identity/scripts/init-env.sh"
# Copied again each time: the identity platform owns them, and the certificate changes on renewal.
for name in BFF_CLIENT_SECRET CERT_ID; do
  value=$(grep "^$name=." "$identity/.env" || true)
  [[ -n $value ]] || { echo "$name is missing from $identity/.env" >&2; exit 1; }
  drop_line "^$name="
  echo "$value" >> "$file"
done
