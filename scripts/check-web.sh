#!/usr/bin/env bash
# Checks that the web proxy of a running stack routes to the right places.
# usage: check-web.sh <implementation>
set -euo pipefail

impl=${1:?usage: check-web.sh <implementation>}
ca="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/$impl/.certs/ca.crt"
app=https://app.localtest.me
failures=0

# status and redirect target of one request to the app
ask() { curl -sS -m 20 --cacert "$ca" --resolve app.localtest.me:443:127.0.0.1 -o /dev/null -w '%{http_code} %{redirect_url}' "$@"; }

check() { # <what> <expected pattern> <actual>
  # shellcheck disable=SC2053 # the pattern is meant to be a glob
  if [[ $3 == $2 ]]; then echo "ok   $1"; else
    echo "FAIL $1: $3"
    failures=$((failures + 1))
  fi
}

check "the start page answers" "200 *" "$(ask "$app/")"
check "/api reaches the BFF, which wants a session" "401 *" "$(ask "$app/api/session")"
check "/oauth starts a sign-in at Keycloak, back to the app" \
  "302 https://auth.localtest.me/realms/platform/*redirect_uri=https%3A%2F%2Fapp.localtest.me%2F*" \
  "$(ask "$app/oauth/login/keycloak")"
check "/logout reaches the BFF, which wants the CSRF header" "403 *" "$(ask -X POST "$app/logout")"
# Any other name: the connection is closed without an answer.
unknown=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' https://127.0.0.1/ || true)
check "an unknown host gets no answer" "000" "$unknown"

exit $((failures > 0))
