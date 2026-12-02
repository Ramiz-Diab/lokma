#!/usr/bin/env bash
# Runs the Supabase migrations + invariant tests on a throwaway Postgres in Docker.
# Usage: bash scripts/test-db.sh
set -euo pipefail
cd "$(dirname "$0")/.."

NAME=lokma-test-db
docker rm -f "$NAME" >/dev/null 2>&1 || true
docker run -d --name "$NAME" -e POSTGRES_PASSWORD=test -e TZ=UTC postgres:16-alpine >/dev/null
trap 'docker rm -f "$NAME" >/dev/null 2>&1 || true' EXIT

for _ in $(seq 1 30); do
  docker exec "$NAME" pg_isready -U postgres >/dev/null 2>&1 && break
  sleep 1
done
sleep 1

run_file() {
  docker exec -i "$NAME" psql -q -o /dev/null -v ON_ERROR_STOP=1 -U postgres -d postgres < "$1"
}

echo "== stub supabase"
run_file supabase/tests/00_stub_supabase.sql
for f in supabase/migrations/*.sql; do
  echo "== migrate $f"
  run_file "$f"
done
echo "== core tests"
run_file supabase/tests/10_core_test.sql 2>&1 | sed 's/^.*NOTICE:  //'

echo "== housekeeping tests"
run_file supabase/tests/30_housekeeping_test.sql 2>&1 | sed 's/^.*NOTICE:  //'

echo "== privacy tests"
run_file supabase/tests/40_privacy_test.sql 2>&1 | sed 's/^.*NOTICE:  //'

echo "== ai quota tests"
run_file supabase/tests/50_ai_quota_test.sql 2>&1 | sed 's/^.*NOTICE:  //'

echo "== admin tests"
run_file supabase/tests/60_admin_test.sql 2>&1 | sed 's/^.*NOTICE:  //'

echo "== account deletion tests"
run_file supabase/tests/70_account_deletion_test.sql 2>&1 | sed 's/^.*NOTICE:  //'

echo "== avoid list tests"
run_file supabase/tests/80_avoid_list_test.sql 2>&1 | sed 's/^.*NOTICE:  //'

echo "== concurrency test: 30 parallel buyers, 5 portions"
docker exec -i "$NAME" psql -q -o /dev/null -v ON_ERROR_STOP=1 -U postgres -d postgres < supabase/tests/20_concurrency_setup.sql
pids=()
for i in $(seq 1 30); do
  docker exec "$NAME" psql -q -U postgres -d postgres -c "
    set role authenticated;
    select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000001$(printf %02d "$i")', false);
    select public.place_order(test.get('ckitchen')::uuid, public.il_today(), 'pickup',
      jsonb_build_array(jsonb_build_object('dish_id', test.get('cdish'), 'qty', 1)), gen_random_uuid());
  " >/dev/null 2>&1 &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p" || true; done
docker exec -i "$NAME" psql -q -o /dev/null -v ON_ERROR_STOP=1 -U postgres -d postgres <<'SQL'
select test.ok((select count(*) from public.orders where kitchen_id = test.get('ckitchen')::uuid) = 5,
  'exactly 5 of 30 concurrent orders succeeded');
select test.ok((select portions_left from public.dish_days where dish_id = test.get('cdish')::uuid) = 0,
  'portions_left is exactly 0, never negative');
SQL
echo "ALL DATABASE TESTS PASSED"
