#!/usr/bin/env bash
# =====================================================================
# run-test.sh - Executor de testes JMeter para Linux / macOS
# =====================================================================
# Uso:
#   ./run-test.sh load           # Executa teste de carga
#   ./run-test.sh spike          # Executa teste de pico
#   ./run-test.sh load 500 90    # Sobrescreve threads e RPS
#
# Pre-requisitos:
#   - Apache JMeter 5.6.x instalado
#   - Variavel JMETER_HOME apontando para a pasta do JMeter
#     OU 'jmeter' no PATH
# =====================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

TEST_TYPE="${1:-load}"
EXTRA_ARGS=("${@:2}")

# Resolve binario do JMeter
if command -v jmeter >/dev/null 2>&1; then
    JMETER_BIN="jmeter"
elif [[ -n "${JMETER_HOME:-}" && -x "$JMETER_HOME/bin/jmeter" ]]; then
    JMETER_BIN="$JMETER_HOME/bin/jmeter"
else
    echo "ERRO: JMeter nao encontrado. Defina JMETER_HOME ou adicione jmeter ao PATH."
    exit 1
fi

case "$TEST_TYPE" in
    load)
        JMX="$PROJECT_ROOT/test-plans/blazedemo-load-test.jmx"
        REPORT_DIR="$PROJECT_ROOT/reports/load-test"
        ;;
    spike)
        JMX="$PROJECT_ROOT/test-plans/blazedemo-spike-test.jmx"
        REPORT_DIR="$PROJECT_ROOT/reports/spike-test"
        ;;
    *)
        echo "Tipo invalido: $TEST_TYPE (use 'load' ou 'spike')"
        exit 1
        ;;
esac

# Limpa relatorios anteriores
rm -rf "$REPORT_DIR"
mkdir -p "$REPORT_DIR"

echo "==========================================================="
echo " Executando teste: $TEST_TYPE"
echo " JMX:    $JMX"
echo " Output: $REPORT_DIR"
echo "==========================================================="

"$JMETER_BIN" -n \
    -t "$JMX" \
    -l "$REPORT_DIR/result.jtl" \
    -e -o "$REPORT_DIR/html-report" \
    -j "$REPORT_DIR/jmeter.log" \
    -q "$SCRIPT_DIR/user.properties" \
    "${EXTRA_ARGS[@]}"

echo "==========================================================="
echo " Execucao concluida!"
echo " Relatorio HTML: $REPORT_DIR/html-report/index.html"
echo "==========================================================="
