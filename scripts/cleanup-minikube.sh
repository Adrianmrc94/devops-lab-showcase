#!/bin/bash

# Script de limpieza completa de Minikube
# Resuelve problemas de IP en uso y redes conflictivas
# Versión: 3.0 - Limpieza profunda
# Fecha: 20 de octubre de 2025

set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_status() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

print_status "=== Limpieza Completa de Minikube ==="

# 1. Matar todos los procesos de minikube
print_status "Paso 1: Matando procesos minikube..."
pkill -9 minikube 2>/dev/null || print_warning "No hay procesos minikube corriendo"
sleep 2

# 2. Eliminar todos los contenedores relacionados con minikube
print_status "Paso 2: Eliminando contenedores minikube..."
docker ps -aq --filter "name=minikube" | xargs -r docker rm -f 2>/dev/null || true
docker ps -aq --filter "label=name.minikube.sigs.k8s.io" | xargs -r docker rm -f 2>/dev/null || true
sleep 2

# 3. Eliminar el cluster con minikube delete
print_status "Paso 3: Ejecutando minikube delete..."
timeout 30s minikube delete --all --purge 2>/dev/null || print_warning "Delete completado o no había cluster"
sleep 2

# 4. Limpiar directorios de minikube
print_status "Paso 4: Limpiando directorios de configuración..."
rm -rf ~/.minikube 2>/dev/null || true
rm -rf ~/.kube/cache 2>/dev/null || true
rm -rf /tmp/juju* 2>/dev/null || true
rm -rf /tmp/minikube* 2>/dev/null || true

# 5. Desconectar Jenkins de la red minikube (si existe)
print_status "Paso 5: Desconectando Jenkins de red minikube..."
if docker network inspect minikube >/dev/null 2>&1; then
    docker network disconnect minikube jenkins 2>/dev/null || print_warning "Jenkins no estaba conectado"
fi

# 6. Eliminar TODAS las redes de minikube
print_status "Paso 6: Eliminando redes de minikube..."
docker network ls --format '{{.Name}}' | grep -E '^minikube|^mk-' | while read net; do
    print_status "  Eliminando red: $net"
    docker network rm "$net" 2>/dev/null || print_warning "  No se pudo eliminar $net"
done

# 7. Limpiar redes huérfanas y sin usar
print_status "Paso 7: Limpiando redes huérfanas..."
docker network prune -f >/dev/null 2>&1 || true

# 8. Verificar que no queden contenedores con la IP problemática
print_status "Paso 8: Verificando contenedores con IPs de minikube..."
docker ps -a --format '{{.ID}}\t{{.Names}}' | while read id name; do
    if docker inspect "$id" 2>/dev/null | grep -q "192.168.49"; then
        print_warning "Contenedor $name ($id) tiene IP 192.168.49.x, eliminando..."
        docker rm -f "$id" 2>/dev/null || true
    fi
done

# 9. Reiniciar servicio de Docker (opcional pero ayuda)
print_status "Paso 9: Reiniciando servicio de Docker..."
print_warning "Esto detendrá todos los contenedores temporalmente"
read -p "¿Deseas reiniciar Docker? (s/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Ss]$ ]]; then
    if command -v systemctl >/dev/null 2>&1; then
        sudo systemctl restart docker
        sleep 5
        print_success "Docker reiniciado"
    else
        print_warning "systemctl no disponible, reinicia Docker manualmente"
    fi
else
    print_status "Saltando reinicio de Docker"
fi

# 10. Verificación final
print_status "Paso 10: Verificación final..."
print_status "Redes Docker actuales:"
docker network ls | grep -E 'NETWORK|minikube|devops'

print_status "Contenedores corriendo:"
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'

print_success "=== Limpieza Completada ==="
echo ""
print_status "Ahora puedes ejecutar el script de setup:"
echo "  ./setup-registry-k8s-fixed-v4.sh"
