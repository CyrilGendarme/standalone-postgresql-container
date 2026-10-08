#!/bin/bash
set -e

# Start Postgres server in the background
docker-entrypoint.sh postgres &

# Wait for PostgreSQL to be ready before running commands
until pg_isready -U "$POSTGRES_USER"; do
  echo "Waiting for PostgreSQL to start..."
  sleep 1
done


# # Use to clean the databases (mostly used during development)
# /docker-entrypoint-initdb.d/empty_dbs.sh 
# /docker-entrypoint-initdb.d/truncate_db_tables.sh

# Run your DB/user creation/fix script
/docker-entrypoint-initdb.d/create_multiple_dbs.sh

# Wait for the Postgres server process to finish (keep container alive)
wait
