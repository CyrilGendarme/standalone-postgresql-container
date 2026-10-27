#!/bin/bash
set -e

# Start Postgres server in the background
docker-entrypoint.sh postgres &

# Wait for PostgreSQL to be ready before running commands.
# Check over TCP: the temporary server used during first-run init only listens on the socket.
until pg_isready -h 127.0.0.1 -U "$POSTGRES_USER"; do
  echo "Waiting for PostgreSQL to start..."
  sleep 1
done


# # Use to clean the databases (mostly used during development)
# /usr/local/bin/db-scripts/empty_dbs.sh 
# /usr/local/bin/db-scripts/truncate_db_tables.sh

# Run your DB/user creation/fix script
/docker-entrypoint-initdb.d/create_multiple_dbs.sh

# Wait for the Postgres server process to finish (keep container alive)
wait
