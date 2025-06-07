#!/bin/bash
set -e

echo "[INFO] Starting custom DB initialization script..."

if [[ -f /docker-entrypoint-initdb.d/.env.db_secrets ]]; then
  echo "[INFO] Loading secrets from .env.db_secrets..."
  source /docker-entrypoint-initdb.d/.env.db_secrets
else
  echo "[ERROR] Secrets file not found: /docker-entrypoint-initdb.d/.env.db_secrets"
  exit 1
fi

declare -a DBS=(
  "$DB_1_NAME:$DB_1_USER:$DB_1_PASS"
  "$DB_2_NAME:$DB_2_USER:$DB_2_PASS"
  "$DB_3_NAME:$DB_3_USER:$DB_3_PASS"
)

for ENTRY in "${DBS[@]}"; do
  IFS=":" read -r DB_NAME DB_USER DB_PASSWORD <<< "$ENTRY"

  # Skip if any value is empty
  if [[ -z "$DB_NAME" || -z "$DB_USER" || -z "$DB_PASSWORD" ]]; then
    echo "[WARN] Skipping empty or incomplete entry: '$ENTRY'"
    continue
  fi

  echo "[INFO] Processing database: $DB_NAME and user: $DB_USER"

  # Check if user exists
  USER_EXISTS=$(psql -U "$POSTGRES_USER" -tAc "SELECT 1 FROM pg_roles WHERE rolname='$DB_USER'")

  if [[ "$USER_EXISTS" == "1" ]]; then
    echo "[INFO] User $DB_USER exists. Updating password."
    psql -U "$POSTGRES_USER" -c "ALTER USER $DB_USER WITH PASSWORD '$DB_PASSWORD';"
  else
    echo "[INFO] Creating user $DB_USER."
    psql -U "$POSTGRES_USER" -c "CREATE USER $DB_USER WITH PASSWORD '$DB_PASSWORD';"
  fi

  # Check if database exists
  DB_EXISTS=$(psql -U "$POSTGRES_USER" -tAc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'")

  if [[ "$DB_EXISTS" == "1" ]]; then
    echo "[INFO] Database $DB_NAME already exists. Skipping creation."
  else
    echo "[INFO] Creating database $DB_NAME owned by $DB_USER."
    psql -U "$POSTGRES_USER" -c "CREATE DATABASE $DB_NAME OWNER $DB_USER;"
  fi
done
