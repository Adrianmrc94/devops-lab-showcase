#!/bin/bash

echo "🛑 Deteniendo port-forward de Maven..."

if [ -f /tmp/port-forward-maven.pid ]; then
    PID=$(cat /tmp/port-forward-maven.pid)
    if ps -p $PID > /dev/null; then
        kill $PID
        echo "✓ Port-forward detenido (PID: $PID)"
    else
        echo "⚠ Proceso ya no existe"
    fi
    rm /tmp/port-forward-maven.pid
else
    echo "⚠ Archivo PID no encontrado, intentando detener todos en puerto 8082..."
    pkill -f "kubectl port-forward.*8082:80"
fi

echo "✓ Listo"

