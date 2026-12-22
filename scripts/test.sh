#!/usr/bin/env bash
# Roda `swift test` nas Command Line Tools (sem Xcode). Repassa os argumentos ao `swift test`.
# Motivo: as CLT trazem o Testing.framework fora do caminho padrão, e o SwiftPM compila o
# runner gerado sem `-F`; sem isso `canImport(Testing)` é falso e `swift test` termina com
# exit 0 SEM executar nenhum teste. Ver docs/dev-setup.md.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
FW="/Library/Developer/CommandLineTools/Library/Developer/Frameworks"
LIB="/Library/Developer/CommandLineTools/Library/Developer/usr/lib"
if [ -d "$FW/Testing.framework" ]; then
  exec swift test \
    -Xswiftc -F -Xswiftc "$FW" \
    -Xlinker -F -Xlinker "$FW" \
    -Xlinker -rpath -Xlinker "$FW" \
    -Xlinker -rpath -Xlinker "$LIB" \
    "$@"
fi
exec swift test "$@"
