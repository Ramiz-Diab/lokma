#!/usr/bin/env bash
# Runs every test suite. Needs Docker, local Supabase (npx supabase start)
# and the Edge Functions server (npx supabase functions serve) running.
set -euo pipefail
cd "$(dirname "$0")/.."
echo "== 0/4 AI rules (Deno)"; MSYS_NO_PATHCONV=1 docker run --rm -v "$(pwd -W 2>/dev/null || pwd)/supabase/functions:/app" -w /app denoland/deno:2.5.6 deno test _shared/rules_test.ts 2>&1 | sed "s/\[[0-9;]*m//g" | grep -E "passed|failed" | tail -1
echo "== 1/4 database invariants (throwaway Postgres)"; bash scripts/test-db.sh | tail -1
echo "== 2/4 API smoke test (local Supabase)";       node scripts/smoke.mjs | tail -1; node scripts/ai-smoke.mjs | tail -1; node scripts/account-smoke.mjs | tail -1
cd app
echo "== 3/4 Flutter analyze + unit tests";          flutter analyze | tail -1; flutter test | tail -1
echo "== 4/4 Flutter integration (local Supabase)";  LOKMA_IT=1 flutter test test/integration --concurrency=1 --dart-define-from-file=env.json | tail -1
