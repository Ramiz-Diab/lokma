#!/usr/bin/env bash
# Runs every test suite. Needs Docker + local Supabase running (npx supabase start).
set -euo pipefail
cd "$(dirname "$0")/.."
echo "== 1/4 database invariants (throwaway Postgres)"; bash scripts/test-db.sh | tail -1
echo "== 2/4 API smoke test (local Supabase)";       node scripts/smoke.mjs | tail -1
cd app
echo "== 3/4 Flutter analyze + unit tests";          flutter analyze | tail -1; flutter test | tail -1
echo "== 4/4 Flutter integration (local Supabase)";  LOKMA_IT=1 flutter test test/integration --concurrency=1 --dart-define-from-file=env.json | tail -1
