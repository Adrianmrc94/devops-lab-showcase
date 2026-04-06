#!/bin/bash

# Script para resetear completamente Minikube
# Versión: 1.0
# Fecha: 17 de octubre de 2025

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_status "🔄 Reseteando Minikube completamente..."

# 1. FORZAR eliminación del contenedor primero (evita cuelgues)
print_status "Eliminando contenedores Docker de Minikube..."
MINIKUBE_CONTAINERS=$(docker ps -a --filter "name=minikube" --format "{{.Names}}" 2>/dev/null)
if [ -n "$MINIKUBE_CONTAINERS" ]; then
    echo "$MINIKUBE_CONTAINERS" | xargs -r docker rm -f 2>/dev/null && print_success "Contenedores eliminados" || print_warning "Error al eliminar contenedores"
else
    print_warning "No había contenedores para eliminar"
fi

# 2. Eliminar el cluster (con timeout para evitar cuelgues)
print_status "Eliminando cluster de Minikube (con timeout de 30s)..."
timeout 30s minikube delete 2>/dev/null || print_warning "Delete timeout o no había cluster"

# 3. Limpiar directorios de Minikube
print_status "Limpiando directorios de Minikube..."
rm -rf ~/.minikube/machines/minikube 2>/dev/null || true
rm -rf ~/.minikube/profiles/minikube 2>/dev/null || true

# 4. Limpiar redes huérfanas
print_status "Limpiando redes Docker huérfanas..."
docker network prune -f >/dev/null 2>&1

# 5. Recrear red devops-net si no existe
print_status "Verificando red devops-net..."
if ! docker network ls --format "{{.Name}}" | grep -q "^devops-net$"; then
    print_status "Recreando red devops-net..."
    docker network create devops-net
    print_success "Red devops-net recreada"
else
    print_success "Red devops-net existe"
fi

# 6. Limpiar caché de Minikube (opcional)
print_status "Limpiando caché de Minikube..."
rm -rf ~/.minikube/cache/images/* 2>/dev/null || true
rm -rf ~/.minikube/machines/minikube/* 2>/dev/null || true

print_success "✅ Reset completado"
echo ""
print_status "💡 Próximos pasos:"
echo "  1. Ejecuta: ./start-all-devops.sh"
echo "  2. O ejecuta: ./setup-registry-k8s-fixed.sh"
