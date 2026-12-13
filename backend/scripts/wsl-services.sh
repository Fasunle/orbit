#!/usr/bin/env bash
# Local Postgres 16 + PostGIS + Redis without Docker or sudo, for machines where Docker
# isn't available (e.g. Windows + WSL). Everything lives in user space under ~/.orbit-services.
#
#   bash scripts/wsl-services.sh install   # one-off: micromamba + conda-forge packages
#   bash scripts/wsl-services.sh start     # starts Postgres on :5432 and Redis on :6379
#   bash scripts/wsl-services.sh stop
#   bash scripts/wsl-services.sh status
#
# WSL2 forwards localhost ports, so Windows-side `npm test` reaches these at 127.0.0.1.
# If you have Docker, prefer `docker compose up -d` instead.
set -euo pipefail

ROOT="${ORBIT_SERVICES_DIR:-$HOME/.orbit-services}"
MAMBA="$ROOT/bin/micromamba"
ENV_DIR="$ROOT/env"
PGDATA="$ROOT/pgdata"
LOGS="$ROOT/logs"
export MAMBA_ROOT_PREFIX="$ROOT/mamba"

run() { "$MAMBA" run -p "$ENV_DIR" "$@"; }

install() {
  mkdir -p "$ROOT/bin" "$LOGS"
  if [[ ! -x "$MAMBA" ]]; then
    curl -fsSL https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xj -C "$ROOT" bin/micromamba
  fi
  if [[ ! -d "$ENV_DIR" ]]; then
    "$MAMBA" create -y -p "$ENV_DIR" -c conda-forge 'postgresql=16' postgis redis-server
  fi
  if [[ ! -d "$PGDATA" ]]; then
    # Local socket is trusted (only this Linux user can reach it); TCP requires a password
    # and only listens on loopback, which WSL2 forwards to Windows.
    run initdb -D "$PGDATA" -U postgres --auth-local=trust --auth-host=scram-sha-256 --encoding=UTF8 >/dev/null
    echo "listen_addresses = 'localhost'" >>"$PGDATA/postgresql.conf"
  fi
  echo "Installed under $ROOT"
}

start() {
  mkdir -p "$LOGS"
  if ! run pg_ctl -D "$PGDATA" status >/dev/null 2>&1; then
    run pg_ctl -D "$PGDATA" -l "$LOGS/postgres.log" -o "-p 5432 -k /tmp" -w start >/dev/null
  fi
  run psql -h /tmp -U postgres -tc "SELECT 1 FROM pg_roles WHERE rolname='orbit'" | grep -q 1 ||
    run psql -h /tmp -U postgres -c "CREATE ROLE orbit LOGIN SUPERUSER PASSWORD 'orbit'" >/dev/null
  for db in orbit orbit_test; do
    run psql -h /tmp -U postgres -tc "SELECT 1 FROM pg_database WHERE datname='$db'" | grep -q 1 ||
      run psql -h /tmp -U postgres -c "CREATE DATABASE $db OWNER orbit" >/dev/null
  done
  if ! run redis-cli -p 6379 ping >/dev/null 2>&1; then
    run redis-server --port 6379 --bind 127.0.0.1 --daemonize yes --logfile "$LOGS/redis.log" --dir "$ROOT"
  fi
  status
}

stop() {
  run pg_ctl -D "$PGDATA" -m fast stop >/dev/null 2>&1 || true
  run redis-cli -p 6379 shutdown nosave >/dev/null 2>&1 || true
  echo "stopped"
}

status() {
  run pg_ctl -D "$PGDATA" status >/dev/null 2>&1 && echo "postgres: up (:5432)" || echo "postgres: down"
  run redis-cli -p 6379 ping >/dev/null 2>&1 && echo "redis: up (:6379)" || echo "redis: down"
}

case "${1:-}" in
  install) install ;;
  start) start ;;
  stop) stop ;;
  status) status ;;
  *) echo "usage: $0 install|start|stop|status" >&2; exit 1 ;;
esac
