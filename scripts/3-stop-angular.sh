#!/bin/bash

echo "🛑 Deteniendo port-forward..."

if [ -f /tmp/port-forward.pid ]; then
    PID=$(cat /tmp/port-forward.pid)
    if ps -p $PID > /dev/null; then
        kill $PID
        echo "✓ Port-forward detenido (PID: $PID)"
    else
        echo "⚠ Proceso ya no existe"
    fi
    rm /tmp/port-forward.pid
else
    echo "⚠ Archivo PID no encontrado, intentando detener todos..."
    pkill -f "kubectl port-forward.*8081:80"
fi

echo "✓ Listo"
