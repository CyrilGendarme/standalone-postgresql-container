#!/bin/bash
set -e

# Script mostly used during development

#!/bin/bash
set -e

echo "[INFO] Starting custom DB cleanup script..."

if [[ -f /docker-entrypoint-initdb.d/.env.db_secrets ]]; then
  echo "[INFO] Loading secrets from .env.db_secrets..."
  source /docker-entrypoint-initdb.d/.env.db_secrets
else
  echo "[ERROR] Secrets file not found: /docker-entrypoint-initdb.d/.env.db_secrets"
  exit 1
fi

declare -a DBS=(
  "$DB_1_NAME"
  "$DB_2_NAME"
)

declare -a CREDENTIALS=(
  "$DB_1_USER:$DB_1_PASS"
  "$DB_2_USER:$DB_2_PASS"
)

# Optional sanity check
if [[ ${#DBS[@]} -ne ${#CREDENTIALS[@]} ]]; then
  echo "[ERROR] Number of databases and credentials do not match."
  exit 1
fi

# Step 1: Drop and recreate databases
for DB_NAME in "${DBS[@]}"; do
  if [[ -z "$DB_NAME" ]]; then
    echo "[WARN] Empty database name found. Skipping."
    continue
  fi

  DB_EXISTS=$(psql -U "$POSTGRES_USER" -tAc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'")
  if [[ "$DB_EXISTS" == "1" ]]; then
    echo "[INFO] Dropping database $DB_NAME..."
    psql -U "$POSTGRES_USER" -c "DROP DATABASE \"$DB_NAME\";"
  else
    echo "[INFO] Database $DB_NAME does not exist. Skipping drop."
  fi

  echo "[INFO] Recreating database $DB_NAME..."
  psql -U "$POSTGRES_USER" -c "CREATE DATABASE \"$DB_NAME\";"
done
