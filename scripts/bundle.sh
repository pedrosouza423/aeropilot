#!/usr/bin/env bash
# Monta e assina build/AeroPilot.app (ver docs/specs/02-architecture.md, "Bundle e assinatura").
# Uso: scripts/bundle.sh [--debug|--release]   (padrão: --release)
set -euo pipefail

CONFIG="release"
case "${1:-}" in
  ""|--release) CONFIG="release" ;;
  --debug) CONFIG="debug" ;;
  *) echo "Uso: $0 [--debug|--release]" >&2; exit 2 ;;
esac

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
IDENTITY="${AEROPILOT_SIGN_IDENTITY:-AeroPilot Dev}"
APP="build/AeroPilot.app"

swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/AeroPilot" "$APP/Contents/MacOS/AeroPilot"
cp Resources/Info.plist "$APP/Contents/Info.plist"
# Bundles de recursos do SwiftPM (se houver)
for b in "$BIN_DIR"/*.bundle; do
  [ -e "$b" ] && cp -R "$b" "$APP/Contents/Resources/"
done

if security find-identity -v -p codesigning | grep -q "\"$IDENTITY\""; then
  SIGN="$IDENTITY"
else
  SIGN="-"
  echo "AVISO: identidade \"$IDENTITY\" não encontrada; assinando ad-hoc." >&2
  echo "AVISO: as permissões TCC (Acessibilidade, Gravação de Tela…) precisarão ser reconcedidas a cada build." >&2
  echo "       Veja docs/dev-setup.md para criar o certificado." >&2
fi

codesign --force --options runtime --entitlements Resources/AeroPilot.entitlements --sign "$SIGN" "$APP"
echo "Pronto: $ROOT/$APP (assinatura: $SIGN)"
