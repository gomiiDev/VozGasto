#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")/.."
if [ -e .env ]; then
  echo '.env ya existe; se conserva la configuración actual.'
  exit 0
fi
umask 077
printf 'DB_PASSWORD=%s\nJWT_SECRETO=%s\nAPI_PORT=8000\nAPI_BIND=127.0.0.1\n' \
  "$(openssl rand -hex 32)" "$(openssl rand -hex 32)" > .env
echo '.env creado. Ejecuta: docker compose up --build -d --wait'
