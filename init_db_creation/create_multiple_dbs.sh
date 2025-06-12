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

# Step 1: Create databases if missing
for DB_NAME in "${DBS[@]}"; do
  if [[ -z "$DB_NAME" ]]; then
    echo "[WARN] Empty database name found. Skipping."
    continue
  fi

  DB_EXISTS=$(psql -U "$POSTGRES_USER" -tAc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'")
  if [[ "$DB_EXISTS" == "1" ]]; then
    echo "[INFO] Database $DB_NAME already exists. Skipping creation."
  else
    echo "[INFO] Creating database $DB_NAME."
    psql -U "$POSTGRES_USER" -c "CREATE DATABASE $DB_NAME;"
  fi
done

# Step 2: Create or update users and assign ownerships
for i in "${!CREDENTIALS[@]}"; do
  IFS=":" read -r DB_USER DB_PASS <<< "${CREDENTIALS[$i]}"
  DB_NAME="${DBS[$i]}"

  if [[ -z "$DB_USER" || -z "$DB_PASS" ]]; then
    echo "[WARN] Incomplete credentials for database $DB_NAME. Skipping user setup."
    continue
  fi

  USER_EXISTS=$(psql -U "$POSTGRES_USER" -tAc "SELECT 1 FROM pg_roles WHERE rolname='$DB_USER'")
  if [[ "$USER_EXISTS" == "1" ]]; then
    echo "[INFO] User $DB_USER exists. Updating password."
    psql -U "$POSTGRES_USER" -c "ALTER USER $DB_USER WITH PASSWORD '$DB_PASS';"
  else
    echo "[INFO] Creating user $DB_USER."
    psql -U "$POSTGRES_USER" -c "CREATE USER $DB_USER WITH PASSWORD '$DB_PASS';"
  fi

  echo "[INFO] Setting owner of database $DB_NAME to $DB_USER."
  psql -U "$POSTGRES_USER" -c "ALTER DATABASE $DB_NAME OWNER TO $DB_USER;"
done
