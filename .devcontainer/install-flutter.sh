#!/usr/bin/env bash
# Instala el SDK de Flutter dentro del contenedor de desarrollo (opcional, es pesado).
# Quien programe la app movil puede preferir instalar Flutter en su propia maquina
# para usar emuladores o un telefono fisico, que son dificiles de conectar a un contenedor.
set -e

FLUTTER_DIR="$HOME/flutter"
if [ ! -d "$FLUTTER_DIR" ]; then
  sudo apt-get update && sudo apt-get install -y --no-install-recommends curl unzip xz-utils zip libglu1-mesa
  git clone --depth 1 -b stable https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi

grep -q "flutter/bin" "$HOME/.bashrc" || echo 'export PATH="$HOME/flutter/bin:$PATH"' >> "$HOME/.bashrc"
export PATH="$HOME/flutter/bin:$PATH"
flutter --version
flutter config --no-analytics
