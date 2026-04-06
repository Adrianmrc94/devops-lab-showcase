#!/bin/bash

# ============================================ { data-source-line="216"}
# Script para iniciar Maven API con Ingress {#script-para-iniciar-maven-api-con-ingress  data-source-line="217"}
# Ejecutar DESPUÉS de 1-setup-devops.sh {#ejecutar-después-de-1-setup-devopssh  data-source-line="218"}
# ============================================ {#-1  data-source-line="219"}

set -e

# Colores {#colores  data-source-line="223"}
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

print_status() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[✓]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[!]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }

echo ""
echo "🚀 Iniciando API Maven con Ingress"
echo "===================================="
echo ""

# 1. Verificar Minikube {#1-verificar-minikube  data-source-line="240"}
print_status "Verificando Minikube..."
if ! minikube status | grep -q "Running"; then
    print_error "Minikube no está corriendo"
    echo "   Ejecuta primero: cd ~/scripts/daily && ./1-setup-devops.sh"
    exit 1
fi
print_success "Minikube está corriendo"

# 2. Verificar Ingress Controller {#2-verificar-ingress-controller  data-source-line="249"}
print_status "Verificando Ingress Controller..."
if ! kubectl get pods -n ingress-nginx | grep -q "ingress-nginx-controller.*Running"; then
    print_error "Ingress Controller no está corriendo"
    echo "   El script 2-start-angular.sh debería haberlo iniciado"
    exit 1
fi
print_success "Ingress Controller está corriendo"

# 3. Verificar que la app Maven está desplegada {#3-verificar-que-la-app-maven-está-desplegada  data-source-line="258"}
print_status "Verificando deployment de Maven..."
if ! kubectl get deployment petclinic-maven &>/dev/null; then
    print_warning "Deployment no encontrado, aplicando YAML..."
    kubectl apply -f ~/tmp-forks/spring-petclinic-rest/k8s-deployment-maven.yaml
    sleep 10
fi
print_success "Deployment de Maven existe"

# 4. Verificar que el Ingress existe {#4-verificar-que-el-ingress-existe  data-source-line="267"}
print_status "Verificando Ingress para Maven..."
if ! kubectl get ingress petclinic-maven-ingress &>/dev/null; then
    print_warning "Ingress no encontrado, aplicando..."
    kubectl apply -f ~/tmp-forks/spring-petclinic-rest/k8s-ingress-maven.yaml
    sleep 5
fi
print_success "Ingress de Maven configurado"

# 5. Verificar nginx local {#5-verificar-nginx-local  data-source-line="276"}
print_status "Verificando configuración de nginx..."
if [ ! -f /etc/nginx/sites-enabled/maven-proxy ]; then
    print_error "Configuración de nginx no encontrada"
    echo "   Crea el archivo: /etc/nginx/sites-available/maven-proxy"
    exit 1
fi
print_success "Nginx configurado para Maven"

# 6. Matar port-forward previo si existe {#6-matar-port-forward-previo-si-existe  data-source-line="285"}
print_status "Limpiando port-forward anteriores en 8082..."
pkill -f "kubectl port-forward.*8082:80" 2>/dev/null || true
sleep 2

# 7. Iniciar port-forward en background {#7-iniciar-port-forward-en-background  data-source-line="290"}
print_status "Iniciando port-forward en puerto 8082..."
kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 8082:80 > /tmp/port-forward-maven.log 2>&1 &
PF_PID=$!
echo $PF_PID > /tmp/port-forward-maven.pid
sleep 3

# 8. Verificar que el port-forward está corriendo {#8-verificar-que-el-port-forward-está-corriendo  data-source-line="297"}
if ! ps -p $PF_PID > /dev/null; then
    print_error "Port-forward falló al iniciar"
    cat /tmp/port-forward-maven.log
    exit 1
fi
print_success "Port-forward iniciado (PID: $PF_PID)"

# 9. Verificar puerto 8082 {#9-verificar-puerto-8082  data-source-line="305"}
if ! netstat -tuln | grep -q ":8082"; then
    print_error "Puerto 8082 no está escuchando"
    exit 1
fi
print_success "Puerto 8082 escuchando"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ API Maven lista para acceder"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📍 URL de acceso:"
echo "   http://prueba.local.maven"
echo ""
echo "🔬 Endpoints de prueba:"
echo "   http://prueba.local.maven/petclinic/api/owners"
echo "   http://prueba.local.maven/petclinic/api/vets"
echo "   http://prueba.local.maven/petclinic/swagger-ui.html"
echo ""
echo "🔍 Verificar recursos:"
echo "   kubectl get pods | grep maven"
echo "   kubectl get ingress petclinic-maven-ingress"
echo ""
echo "📊 Ver logs:"
echo "   kubectl logs -f deployment/petclinic-maven"
echo "   tail -f /tmp/port-forward-maven.log"
echo ""
echo "🛑 Para detener:"
echo "   kill $PF_PID"
echo "   # O: cd ~/scripts/daily && ./5-stop-maven.sh"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
