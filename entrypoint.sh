#!/bin/bash
set -e

# Postgres runs as a child of this script (the DB/user script below runs once it is ready), so
# this script is PID 1: it must pass `docker stop`'s SIGTERM on to Postgres, which then shuts
# down cleanly (smart shutdown, checkpoint written). Without it Docker kills it after the grace
# period (stop_grace_period, docker-compose.yml) and the next start goes through crash recovery.
docker-entrypoint.sh postgres "$@" &
PG_PID=$!

shutdown() {
  echo "[INFO] Stop signal received, shutting PostgreSQL down..."
  kill -TERM "$PG_PID" 2>/dev/null || true
  wait "$PG_PID"
  exit $?
}
trap shutdown TERM INT

# Wait for PostgreSQL to be ready before running commands.
# Check over TCP: the temporary server used during first-run init only listens on the socket.
until pg_isready -q -h 127.0.0.1 -U "$POSTGRES_USER" -d postgres; do
  if ! kill -0 "$PG_PID" 2>/dev/null; then
    echo "[ERROR] PostgreSQL exited during startup."
    wait "$PG_PID"
    exit $?
  fi
  echo "Waiting for PostgreSQL to start..."
  sleep 1
done

# # Use to clean the databases (mostly used during development)
# /usr/local/bin/db-scripts/empty_dbs.sh
# /usr/local/bin/db-scripts/truncate_db_tables.sh

# Run your DB/user creation/fix script
/docker-entrypoint-initdb.d/create_multiple_dbs.sh

# Keep the container alive as long as Postgres runs. `wait` is interrupted by the trap above.
wait "$PG_PID"
