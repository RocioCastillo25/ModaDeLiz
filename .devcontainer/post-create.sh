#!/usr/bin/env bash
# Se ejecuta una vez al crear el contenedor de desarrollo.
set -e

# Dependencias de la API
if [ -f api/package.json ]; then
  (cd api && npm install)
fi

# Copia las variables de ejemplo si aun no existe .env
[ -f .env ] || cp .env.example .env

echo ""
echo "Entorno listo. Para levantar el sistema:  docker compose up -d --build"
echo "Flutter (opcional, ~1 GB):  bash .devcontainer/install-flutter.sh"
