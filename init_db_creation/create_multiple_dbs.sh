#!/bin/bash
set -e

# Load secrets from hidden file
source /docker-entrypoint-initdb.d/.db_secrets.env

# Construct array from loaded values
declare -a DBS=(
  "$DB_1_NAME:$DB_1_USER:$DB_1_PASS"
  "$DB_2_NAME:$DB_2_USER:$DB_2_PASS"
  "$DB_3_NAME:$DB_3_USER:$DB_3_PASS"
)

for ENTRY in "${DBS[@]}"; do
  IFS=":" read -r DB_NAME DB_USER DB_PASSWORD <<< "$ENTRY"

  echo "Creating database: $DB_NAME"
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
    DO \$\$
    BEGIN
      IF NOT EXISTS (SELECT FROM pg_database WHERE datname = '$DB_NAME') THEN
        CREATE DATABASE "$DB_NAME";
      END IF;
    END
    \$\$;

    CREATE USER IF NOT EXISTS "$DB_USER" WITH PASSWORD '$DB_PASSWORD';
    GRANT ALL PRIVILEGES ON DATABASE "$DB_NAME" TO "$DB_USER";
EOSQL

done
