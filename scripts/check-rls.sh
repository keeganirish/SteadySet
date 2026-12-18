#!/usr/bin/env bash
# Every table created in supabase/migrations must enable and force RLS (S-01).
set -euo pipefail
readonly MIGRATIONS_DIR="${1:-supabase/migrations}"
[[ -d "$MIGRATIONS_DIR" ]] || { echo "No ${MIGRATIONS_DIR}; skipping."; exit 0; }

sql="$(cat "$MIGRATIONS_DIR"/*.sql | tr '[:upper:]' '[:lower:]')"
tables="$(grep -oE 'create table( if not exists)? ([a-z_]+\.)?[a-z_]+' <<<"$sql" | awk '{ print $NF }' | sort -u)"

status=0
count=0
for table in $tables; do
  count=$((count + 1))
  name="${table#*.}"
  if ! grep -qE "alter table( only)? ([a-z_]+\.)?${name} enable row level security" <<<"$sql"; then
    echo "::error::Table ${table} does not enable row level security (S-01)."
    status=1
  fi
  if ! grep -qE "alter table( only)? ([a-z_]+\.)?${name} force row level security" <<<"$sql"; then
    echo "::error::Table ${table} does not force row level security (S-01)."
    status=1
  fi
  if ! grep -qE "create policy [^;]* on ([a-z_]+\.)?${name}[^;]*auth\.uid\(\)" <<<"$sql"; then
    echo "::error::Table ${table} has no policy scoped to auth.uid() (S-01)."
    status=1
  fi
done
echo "Checked ${count} table(s)."
exit "$status"
