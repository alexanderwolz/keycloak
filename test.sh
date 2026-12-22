#!/bin/bash
# Copyright (C) 2026 Alexander Wolz <mail@alexanderwolz.de>
#
# Builds the image locally for each DB vendor, starts it via compose and
# runs smoke tests against the Keycloak API.
#
# Usage: ./test.sh [postgres|mariadb|all]   (default: all)

set -euo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

BASE_URL="https://localhost:8443"
WAIT_TIMEOUT=300
TEST_REALM="smoke-test"

log()  { echo "[test] $*"; }
fail() { echo "[FAIL] $*" >&2; return 1; }

http() { curl -sk --max-time 20 "$@"; }

compose=()
cleanup() {
  if [ "${#compose[@]}" -gt 0 ]; then
    "${compose[@]}" down -v --remove-orphans >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

run_for() {
  local db="$1"
  local file="docker-compose.${db}.yml"
  local project="kc-test-${db}"
  compose=(docker compose -p "$project" -f "$file")

  log "=== $db ==="
  cleanup

  log "building and starting ($file)"
  "${compose[@]}" up -d --build --wait --wait-timeout "$WAIT_TIMEOUT" \
    || { "${compose[@]}" logs --tail 80 keycloak; fail "$db: stack did not become healthy"; }

  log "requesting admin token"
  local response token
  response=$(http -w '\n[http %{http_code}]' -d grant_type=password -d client_id=admin-cli -d username=admin -d password=admin \
    "$BASE_URL/realms/master/protocol/openid-connect/token" || true)
  token=$(echo "$response" | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4 || true)
  if [ -z "$token" ]; then
    echo "$response" >&2
    "${compose[@]}" logs --tail 40 keycloak >&2
    fail "$db: no access token received"
  fi

  local auth=(-H "Authorization: Bearer $token")

  log "OIDC discovery"
  http "$BASE_URL/realms/master/.well-known/openid-configuration" | grep -q '"issuer"' \
    || fail "$db: discovery document missing"

  log "metrics SPI"
  [ "$(http -o /dev/null -w '%{http_code}' "$BASE_URL/realms/master/metrics")" = "200" ] \
    || fail "$db: metrics endpoint did not return 200"

  log "admin API: list realms"
  http "${auth[@]}" "$BASE_URL/admin/realms" | grep -q '"realm":"master"' \
    || fail "$db: master realm not listed"

  log "admin API: create realm (DB write)"
  local create
  create=$(http -w '\n[http %{http_code}]' "${auth[@]}" -H 'Content-Type: application/json' \
    -d "{\"realm\":\"$TEST_REALM\",\"enabled\":true}" "$BASE_URL/admin/realms" || true)
  echo "$create" | grep -q '\[http 201\]' || { echo "$create" >&2; fail "$db: realm creation failed"; }

  log "admin API: read realm back"
  http "${auth[@]}" "$BASE_URL/admin/realms/$TEST_REALM" | grep -q "\"realm\":\"$TEST_REALM\"" \
    || fail "$db: created realm not readable"

  log "admin API: delete realm"
  [ "$(http -o /dev/null -w '%{http_code}' -X DELETE "${auth[@]}" "$BASE_URL/admin/realms/$TEST_REALM")" = "204" ] \
    || fail "$db: realm deletion failed"

  log "verifying schema in the $db database"
  local tables
  case "$db" in
    postgres) tables=$("${compose[@]}" exec -T database psql -U keycloak -d keycloak -tAc \
                "SELECT count(*) FROM information_schema.tables WHERE lower(table_name)='realm'") ;;
    mariadb)  tables=$("${compose[@]}" exec -T database mariadb -ukeycloak -pkeycloak keycloak -N -e \
                "SELECT count(*) FROM information_schema.tables WHERE lower(table_name)='realm'") ;;
  esac
  [ "$(echo "$tables" | tr -d '[:space:]')" -ge 1 ] || fail "$db: Keycloak tables not found in database"

  cleanup
  log "$db: OK"
}

# self-signed keystore is required by the compose files
if [ ! -f certs/keystore.p12 ]; then
  log "generating certs"
  bash certs/make_certs.sh >/dev/null 2>&1
fi

target="${1:-all}"
case "$target" in
  postgres|mariadb) dbs=("$target") ;;
  all)              dbs=(postgres mariadb) ;;
  *) echo "usage: $0 [postgres|mariadb|all]" >&2; exit 2 ;;
esac

for db in "${dbs[@]}"; do
  run_for "$db"
done

log "all tests passed: ${dbs[*]}"
