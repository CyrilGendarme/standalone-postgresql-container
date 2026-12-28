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

# psql connects to a DB named after the user by default; use the always-present maintenance DB
export PGDATABASE=postgres

# Dynamically gather DB_* environment variables
declare -a DBS=()
declare -a CREDENTIALS=()

# Get all DB_NAME_X variables
for VAR in $(compgen -v | grep -E '^DB_NAME_[0-9]+$'); do
  IDX="${VAR##*_}"  # Extract the number, e.g., from DB_NAME_2 get "2"
  DB_NAME="${!VAR}"

  DB_USER_VAR="DB_USER_$IDX"
  DB_PASS_VAR="DB_PASS_$IDX"

  DB_USER="${!DB_USER_VAR:-}"
  DB_PASS="${!DB_PASS_VAR:-}"

  if [[ -n "$DB_NAME" ]]; then
    DBS+=("$DB_NAME")
    if [[ -n "$DB_USER" && -n "$DB_PASS" ]]; then
      CREDENTIALS+=("$DB_USER:$DB_PASS")
    else
      CREDENTIALS+=(":")  # Keep index alignment; warn later if incomplete
    fi
  fi
done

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

  # Grant privileges on public schema so migrations can run
  echo "[INFO] Granting privileges on public schema to $DB_USER in $DB_NAME."
  psql -U "$POSTGRES_USER" -d "$DB_NAME" -c "GRANT ALL PRIVILEGES ON SCHEMA public TO $DB_USER;"

  # Postgres lets every user connect to every database by default: only the owner here, and the
  # users given the right by name (e.g. the engine's engine_worker, scripts/create_worker_db_role.sql)
  echo "[INFO] Connections to $DB_NAME limited to its own users."
  psql -U "$POSTGRES_USER" -c "REVOKE CONNECT, TEMPORARY ON DATABASE $DB_NAME FROM PUBLIC;"
done
