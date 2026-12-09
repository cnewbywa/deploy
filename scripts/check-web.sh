#!/usr/bin/env bash
# Checks that the web proxy of a running stack routes to the right places. Needs the identity platform
# running too (the sign-in redirect comes from Keycloak).
# usage: check-web.sh
set -euo pipefail

ca="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/identity/.certs/ca.crt"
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

# whole answer, headers included
get() { curl -sS -m 20 --cacert "$ca" --resolve app.localtest.me:443:127.0.0.1 -i "$@" | tr -d '\r'; }

start=$(get "$app/")
check "the start page is the app" "*<div id=\"root\">*" "$start"
check "it forbids framing and foreign scripts" "*Content-Security-Policy: default-src 'self';*frame-ancestors 'none'*" "$start"
check "it forbids content sniffing" "*X-Content-Type-Options: nosniff*" "$start"
check "it limits the referrer" "*Referrer-Policy: strict-origin-when-cross-origin*" "$start"
check "the start page is not kept without asking again" "*Cache-Control: no-cache*" "$start"
page=$(get "$app/profile")
check "a page of the app can be opened directly" "*<div id=\"root\">*" "$page"
check "that page has the security headers too" "*Content-Security-Policy:*X-Content-Type-Options: nosniff*Referrer-Policy:*" "$page"
script=$(grep -o '/assets/[^"]*\.js' <<<"$start" | head -n 1 || true)
asset=$(get --head "$app${script:-/assets/none.js}")
check "the app's script is served as a script" "HTTP/* 200*Content-Type: *javascript*" "$asset"
check "a built file may be kept for a year" "*Cache-Control: max-age=31536000*" "$asset"
check "a built file has the security headers too" "*Content-Security-Policy:*X-Content-Type-Options: nosniff*Referrer-Policy:*" "$asset"
check "a missing file is not answered with the start page" "404 *" "$(ask "$app/assets/none.js")"
check "/sign-in leads to the sign-in" "302 $app/oauth/login/keycloak" "$(ask "$app/sign-in")"
check "/account-settings leads to Keycloak's account pages" \
  "302 https://auth.localtest.me:8443/realms/platform/account" "$(ask "$app/account-settings")"
check "/api reaches the BFF, which wants a session" "401 *" "$(ask "$app/api/session")"
check "/oauth starts a sign-in at Keycloak, back to the app" \
  "302 https://auth.localtest.me:8443/realms/platform/*redirect_uri=https%3A%2F%2Fapp.localtest.me%2F*" \
  "$(ask "$app/oauth/login/keycloak")"
check "/logout reaches the BFF, which wants the CSRF header" "403 *" "$(ask -X POST "$app/logout")"
# Any other name: the proxy takes the connection and closes it without an answer. curl calls that 52
# or 56; a proxy that is down (7) or a failed handshake (35) is something else.
unknown=$(curl -sk -m 20 -o /dev/null -w '%{http_code}' https://127.0.0.1/) && code=0 || code=$?
check "an unknown host gets no answer" "000 5[26]" "$unknown $code"

exit $((failures > 0))
