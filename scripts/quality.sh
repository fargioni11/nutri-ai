#!/usr/bin/env bash
# Local/CI quality gate. Usage: scripts/quality.sh [api|mobile|all]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="${1:-all}"

api() {
  cd "$ROOT/apps/api"
  echo "== api: generate";      npx prisma generate >/dev/null
  echo "== api: format";        pnpm format:check
  echo "== api: lint";          pnpm lint
  echo "== api: typecheck";     pnpm typecheck
  echo "== api: unit tests";    pnpm test
  if [ -n "${DATABASE_URL_TEST:-}" ] || pg_isready -h localhost -q 2>/dev/null; then
    echo "== api: e2e tests";   pnpm test:e2e
  else
    echo "!! api: e2e SKIPPED (no PostgreSQL reachable; set DATABASE_URL_TEST)"; exit 1
  fi
  echo "== api: build";         pnpm build
  echo "== api: OpenAPI drift"
  DATABASE_URL=postgresql://x:y@127.0.0.1:1/none JWT_ACCESS_SECRET=openapi-export-only-openapi-export-00 \
    node dist/src/scripts/export-openapi.js >/dev/null
  git -C "$ROOT" diff --exit-code -- packages/contracts/openapi.json \
    || { echo "!! OpenAPI contract changed: review and commit packages/contracts/openapi.json"; exit 1; }
}

mobile() {
  cd "$ROOT/apps/mobile"
  echo "== mobile: pub get";    flutter pub get >/dev/null
  echo "== mobile: format";     dart format --output=none --set-exit-if-changed lib test integration_test
  echo "== mobile: analyze";    flutter analyze
  echo "== mobile: test";       flutter test
}

case "$TARGET" in
  api) api ;;
  mobile) mobile ;;
  all) api; mobile ;;
  *) echo "unknown target $TARGET"; exit 2 ;;
esac
echo "== quality gate passed ($TARGET)"
