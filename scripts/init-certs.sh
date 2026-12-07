#!/usr/bin/env bash
# Creates <implementation>/.certs for local HTTPS when missing or about to expire.
# usage: init-certs.sh <implementation>   (the folder is gitignored)
#
# The certificate authority signs one certificate and its key is then thrown away, and it may only
# name localtest.me: trusting ca.crt on your machine therefore can not be used against other sites.
set -euo pipefail

impl=${1:?usage: init-certs.sh <implementation>}
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/$impl"
certs="$dir/.certs"
[[ -d $dir ]] || { echo "no such implementation: $impl" >&2; exit 1; }

# Kept while everything is there and valid for another 30 days.
if [[ -s $certs/server.key && -s $certs/truststore.p12 ]] &&
  openssl x509 -checkend 2592000 -noout -in "$certs/server.crt" >/dev/null 2>&1; then
  exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -noenc -days 825 \
  -subj "/CN=Unnamed local development CA" \
  -addext "basicConstraints=critical,CA:TRUE,pathlen:0" \
  -addext "keyUsage=critical,keyCertSign" \
  -addext "nameConstraints=critical,permitted;DNS:localtest.me" \
  -keyout "$work/ca.key" -out "$work/ca.crt" 2>/dev/null
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -noenc -days 825 \
  -subj "/CN=localtest.me" \
  -addext "basicConstraints=critical,CA:FALSE" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=serverAuth" \
  -addext "subjectAltName=DNS:app.localtest.me,DNS:auth.localtest.me" \
  -CA "$work/ca.crt" -CAkey "$work/ca.key" \
  -keyout "$work/server.key" -out "$work/server.crt" 2>/dev/null
# For the Java services. It holds only the public certificate, so the password protects nothing.
openssl pkcs12 -export -nokeys -in "$work/ca.crt" -jdktrust anyExtendedKeyUsage \
  -passout pass:changeit -out "$work/truststore.p12"

mkdir -p "$certs"
chmod 700 "$certs" # the files are readable by the containers, the folder only by you
for file in ca.crt server.crt server.key truststore.p12; do
  install -m 644 "$work/$file" "$certs/$file"
done
echo "New local certificates in $impl/.certs. Browsers need to trust $impl/.certs/ca.crt (see README.md)."
