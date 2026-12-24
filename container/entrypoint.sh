#!/bin/sh
set -e

if [ -z "${DATABASE_URL}" ]; then
    echo "ERROR: No DATABASE_URL environment variable set."
    echo "Please provide a valid PostgreSQL connection URL using the DATABASE_URL environment variable."
    echo "Example: DATABASE_URL=postgresql://user:password@host:port/database"
    exit 1
fi

case "$DATABASE_URL" in
    postgresql*) ;;
    *)
        echo "ERROR: Only PostgreSQL databases are supported."
        echo "DATABASE_URL must start with postgresql://"
        exit 1
        ;;
esac

DB_HOST=$(echo "$DATABASE_URL" | sed -n 's/.*@\([^:]*\).*/\1/p')
DB_PORT=$(echo "$DATABASE_URL" | sed -n 's/.*:\([0-9]*\)\/.*/\1/p')

if [ -n "$DB_HOST" ] && [ -n "$DB_PORT" ]; then
    echo "Waiting for PostgreSQL database at $DB_HOST:$DB_PORT..."
    /wait-for-it.sh "$DB_HOST" "$DB_PORT" 60
fi

if [ -z "${JWT_SECRET}" ]; then
    echo "WARNING: No JWT_SECRET environment variable set. Using insecure default value!"
    echo "WARNING: This is fine for development but must be changed in production!"
    export JWT_SECRET="default-jwt-secret-change-in-production"
fi

if [ "$#" -gt 0 ]; then
    echo "Starting Catkin auth service: $*"
    exec "$@"
fi

PORT="${CATKIN_PORT:-5000}"

echo "Starting Catkin auth service on port ${PORT}..."
exec python -m uvicorn catkin.src.app:app --host 0.0.0.0 --port "${PORT}" ${CATKIN_UVICORN_OPTS:-}