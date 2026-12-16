#!/bin/bash
set -e

# Script to truncate all tables in a database except those in the whitelist
# Mostly used during development

echo "[INFO] Starting DB table cleanup script..."

# Load secrets
SECRETS_FILE="/docker-entrypoint-initdb.d/.env.db_secrets"
if [[ -f "$SECRETS_FILE" ]]; then
  echo "[INFO] Loading secrets from $SECRETS_FILE..."
  # shellcheck source=/dev/null
  source "$SECRETS_FILE"
else
  echo "[ERROR] Secrets file not found: $SECRETS_FILE"
  exit 1
fi

# Database credentials
TARGET_DB="${TARGET_DB:-}"
TARGET_DB_USER="${TARGET_DB_USER:-}"
TARGET_DB_PASS="${TARGET_DB_PASS:-}"

if [[ -z "$TARGET_DB" || -z "$TARGET_DB_USER" || -z "$TARGET_DB_PASS" ]]; then
  echo "[ERROR] TARGET_DB, TARGET_DB_USER, and TARGET_DB_PASS must be defined."
  exit 1
fi

# Tables to exclude from truncation
# WHITELIST_TABLES should be defined in .env.db_secrets, e.g.
# WHITELIST_TABLES=("users" "roles" "important_config")
if [[ -z "${WHITELIST_TABLES[*]}" ]]; then
  echo "[INFO] No whitelist defined. All tables will be truncated."
fi

# Convert array to SQL-friendly format for exclusion
EXCLUDE_SQL=""
for T in "${WHITELIST_TABLES[@]}"; do
  EXCLUDE_SQL+=" AND tablename != '$T'"
done

# Export password for psql
export PGPASSWORD="$TARGET_DB_PASS"

# Generate TRUNCATE commands for all non-whitelisted tables
SQL=$(psql -U "$TARGET_DB_USER" -d "$TARGET_DB" -t -c "
  SELECT 'TRUNCATE TABLE \"' || tablename || '\" RESTART IDENTITY CASCADE;'
  FROM pg_tables
  WHERE schemaname = 'public' $EXCLUDE_SQL;
")

if [[ -z "$SQL" ]]; then
  echo "[INFO] No tables to truncate in $TARGET_DB."
else
  echo "[INFO] Truncating tables in $TARGET_DB..."
  echo "$SQL" | psql -U "$TARGET_DB_USER" -d "$TARGET_DB"
  echo "[INFO] Truncation complete."
fi

# Unset password for safety
unset PGPASSWORD
