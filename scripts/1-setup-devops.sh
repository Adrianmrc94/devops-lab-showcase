#!/bin/bash

# Script mejorado para configuración automática de Minikube con registry
# Versión: 4.0 - Resolución de conflictos de IP
# Fecha: 20 de octubre de 2025
# Mejoras:
# - Limpieza más agresiva de IPs conflictivas
# - Subnet alternativa si 192.168.49.0/24 está ocupada
# - Mejor manejo de errores de red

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

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Verificaciones iniciales
print_status "=== Verificaciones Iniciales ==="

if ! command_exists docker; then
    print_error "Docker no está instalado"
    exit 1
fi

if ! command_exists minikube; then
    print_error "Minikube no está instalado"
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    print_error "Docker daemon no está corriendo"
    exit 1
fi

if ! docker network inspect devops-net >/dev/null 2>&1; then
    print_error "La red devops-net no existe. Créala con: docker network create devops-net"
    exit 1
fi

print_success "Verificaciones iniciales completadas"

# Limpieza previa (sin reiniciar Docker)
print_status "=== Limpieza Rápida ==="

print_status "Matando procesos minikube..."
pkill -9 minikube 2>/dev/null || true
sleep 1

print_status "Eliminando contenedores minikube..."
docker ps -aq --filter "name=minikube" | xargs -r docker rm -f 2>/dev/null || true

print_status "Desconectando Jenkins de red minikube..."
docker network disconnect minikube jenkins 2>/dev/null || true
docker network disconnect minikube registry 2>/dev/null || true

print_status "Eliminando redes minikube..."
docker network ls --format '{{.Name}}' | grep -E '^minikube|^mk-' | xargs -r docker network rm 2>/dev/null || true

print_status "Ejecutando minikube delete..."
timeout 30s minikube delete 2>/dev/null || print_warning "Delete completado o no había cluster"

sleep 2
print_success "Limpieza completada"

# Iniciar Minikube con configuración robusta
print_status "=== Inicio de Minikube ==="

print_status "Iniciando Minikube (1-2 minutos)..."

# Intentar con subnet por defecto primero
MINIKUBE_START_SUCCESS=false
SUBNET_TRIED=""

for attempt in 1 2; do
    if [ $attempt -eq 1 ]; then
        print_status "Intento $attempt: Usando subnet por defecto..."
        EXTRA_ARGS=""
    else
        # Segundo intento con subnet alternativa
        print_status "Intento $attempt: Usando subnet alternativa 192.168.50.0/24..."
        EXTRA_ARGS="--subnet=192.168.50.0/24"
        SUBNET_TRIED="192.168.50.0/24"
    fi
    
    if minikube start \
        --driver=docker \
        --cpus=2 \
        --memory=4096 \
        --insecure-registry="host.docker.internal:5000" \
        --insecure-registry="localhost:5000" \
        $EXTRA_ARGS \
        --force 2>&1 | tee /tmp/minikube-start.log; then
        
        MINIKUBE_START_SUCCESS=true
        print_success "Minikube iniciado exitosamente"
        break
    else
        print_warning "Intento $attempt falló"
        # Limpieza entre intentos
        timeout 20s minikube delete 2>/dev/null || true
        docker ps -aq --filter "name=minikube" | xargs -r docker rm -f 2>/dev/null || true
        docker network ls --format '{{.Name}}' | grep minikube | xargs -r docker network rm 2>/dev/null || true
        sleep 3
    fi
done

if [ "$MINIKUBE_START_SUCCESS" = false ]; then
    print_error "No se pudo iniciar Minikube después de múltiples intentos"
    print_status "Últimas líneas del log:"
    tail -30 /tmp/minikube-start.log
    echo ""
    print_error "SOLUCIÓN: Ejecuta primero el script de limpieza:"
    echo "  ./cleanup-minikube-complete.sh"
    exit 1
fi

if ! docker ps | grep -q minikube; then
    print_error "El contenedor de Minikube no está corriendo"
    exit 1
fi

# Obtener la IP real de Minikube
MINIKUBE_IP=$(minikube ip)
print_status "IP de Minikube: $MINIKUBE_IP"

# Conectar Jenkins a la red de Minikube
print_status "=== Conexión de Redes ==="

print_status "Conectando Jenkins a la red minikube..."
if docker network connect minikube jenkins 2>/dev/null; then
    print_success "Jenkins conectado a red minikube"
else
    print_warning "Jenkins ya estaba conectado a minikube"
fi

print_status "Conectando Registry a la red minikube..."
if docker network connect minikube registry 2>/dev/null; then
    print_success "Registry conectado a red minikube"
else
    print_warning "Registry ya estaba conectado a minikube"
fi

# Configurar /etc/hosts en Minikube
print_status "=== Configuración de Registry ==="

docker exec minikube sh -c "grep -q 'registry.local' /etc/hosts || echo 'host.docker.internal registry.local' >> /etc/hosts" 2>/dev/null

# Verificar acceso al registry
print_status "Verificando acceso al registry..."

MAX_REGISTRY_RETRIES=5
REGISTRY_OK=false

for i in $(seq 1 $MAX_REGISTRY_RETRIES); do
    print_status "Intento $i/$MAX_REGISTRY_RETRIES..."
    if docker exec minikube curl -s http://host.docker.internal:5000/v2/_catalog >/dev/null 2>&1; then
        print_success "Registry accesible desde Minikube"
        IMAGES=$(docker exec minikube curl -s http://host.docker.internal:5000/v2/_catalog 2>/dev/null)
        print_status "Imágenes disponibles: $IMAGES"
        REGISTRY_OK=true
        break
    else
        print_warning "Registry no accesible aún, reintentando..."
        sleep 5
    fi
done

if [ "$REGISTRY_OK" = false ]; then
    print_warning "Registry no accesible, verifica que esté corriendo en puerto 5000"
fi

# Configuración de Kubernetes
print_status "=== Configuración de Kubernetes ==="

print_status "Esperando a que Kubernetes esté listo..."

MAX_RETRIES=12
RETRY_COUNT=0
K8S_READY=false

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    RETRY_COUNT=$((RETRY_COUNT + 1))
    print_status "Intento $RETRY_COUNT/$MAX_RETRIES..."
    
    if kubectl get nodes --request-timeout=10s >/dev/null 2>&1; then
        print_success "Kubernetes está listo"
        K8S_READY=true
        break
    fi
    
    if [ $RETRY_COUNT -lt $MAX_RETRIES ]; then
        sleep 15
    fi
done

if [ "$K8S_READY" = false ]; then
    print_error "Kubernetes no responde"
    minikube status || true
    exit 1
fi

kubectl wait --for=condition=Ready nodes --all --timeout=180s 2>/dev/null || print_warning "Nodos aún iniciando..."

print_status "Creando namespace jenkins..."
kubectl create namespace jenkins --dry-run=client -o yaml | kubectl apply -f -

print_status "Creando Service Account..."
kubectl create serviceaccount jenkins -n jenkins --dry-run=client -o yaml | kubectl apply -f -

print_status "Creando RoleBinding..."
kubectl create rolebinding jenkins-admin-binding \
    --clusterrole=admin \
    --serviceaccount=jenkins:jenkins \
    --dry-run=client -o yaml | kubectl apply -f -

print_success "Configuración de Kubernetes completada"

# Configurar kubeconfig para Jenkins
print_status "=== Configuración de Jenkins ==="

print_status "Generando kubeconfig..."
kubectl config view --flatten --minify > /tmp/kubeconfig-jenkins

sed -i "s|https://127.0.0.1:[0-9]*|https://$MINIKUBE_IP:8443|g" /tmp/kubeconfig-jenkins
sed -i "s|https://192.168.49.2:[0-9]*|https://$MINIKUBE_IP:8443|g" /tmp/kubeconfig-jenkins
sed -i "s|https://192.168.50.2:[0-9]*|https://$MINIKUBE_IP:8443|g" /tmp/kubeconfig-jenkins

docker cp /tmp/kubeconfig-jenkins jenkins:/var/jenkins_home/kubeconfig
docker exec jenkins chown jenkins:jenkins /var/jenkins_home/kubeconfig

print_status "Verificando conectividad desde Jenkins..."
if docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig --insecure-skip-tls-verify get nodes >/dev/null 2>&1; then
    print_success "Jenkins puede acceder a Kubernetes"
else
    print_warning "Jenkins no puede acceder aún a Kubernetes"
fi

# Crear secreto del registry
print_status "=== Creación del Secreto ==="

print_status "Creando secreto del registry..."
kubectl create secret docker-registry registry-secret \
    --docker-server=host.docker.internal:5000 \
    --docker-username=dummy \
    --docker-password=dummy \
    --docker-email=dummy@example.com \
    --dry-run=client -o yaml | kubectl apply -f -

print_success "Secreto del registry creado"

# Desplegar pod de prueba
print_status "=== Despliegue del Pod de Prueba ==="

cat > /tmp/pod-from-registry.yaml << EOF
apiVersion: v1
kind: Pod
metadata:
  name: hello-from-registry
spec:
  containers:
  - name: hello
    image: host.docker.internal:5000/hello-world:latest
    imagePullPolicy: Always
  imagePullSecrets:
  - name: registry-secret
  restartPolicy: Never
EOF

kubectl delete pod hello-from-registry >/dev/null 2>&1 || true
kubectl apply -f /tmp/pod-from-registry.yaml

print_status "Esperando 20 segundos..."
sleep 20

POD_STATUS=$(kubectl get pod hello-from-registry -o jsonpath='{.status.phase}' 2>/dev/null || echo "NotFound")

if [ "$POD_STATUS" = "Succeeded" ]; then
    print_success "Pod completado exitosamente"
    kubectl logs hello-from-registry
else
    print_warning "Estado del pod: $POD_STATUS"
fi

rm -f /tmp/kubeconfig-jenkins /tmp/pod-from-registry.yaml /tmp/minikube-start.log

print_success "=== Configuración Completada ==="
echo ""
echo "📋 RESUMEN DE CONFIGURACIÓN:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Registry:              host.docker.internal:5000"
echo "  Minikube IP:           $MINIKUBE_IP:8443"
if [ -n "$SUBNET_TRIED" ]; then
    echo "  Subnet usada:          $SUBNET_TRIED"
fi
echo "  Secret:                registry-secret"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
print_status "Verificar deployments:"
echo "  kubectl get pods"
echo "  docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig --insecure-skip-tls-verify get pods"
echo "# Dar permisos al usuario jenkins para usar Docker"
echo "docker exec -u root jenkins chmod 666 /var/run/docker.sock"
