#!/bin/bash

echo "🛑 Deteniendo entorno DevOps..."

# 1. Pausar Minikube
echo "⏸️  Deteniendo Minikube..."
minikube stop

echo ""
echo "✅ Sistema detenido correctamente"
echo "💡 Ahora puedes cerrar Docker Desktop"
echo "💡 Mañana ejecuta: ~/start-all-devops.sh"
