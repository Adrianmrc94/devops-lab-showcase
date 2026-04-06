#!/bin/bash

# Script de diagnóstico para conexión Jenkins-Kubernetes
# Ejecutar en el HOST (no en Jenkins)

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}=== Diagnóstico Jenkins-Kubernetes ===${NC}\n"

# 1. Verificar Minikube
echo -e "${YELLOW}1. Verificando Minikube...${NC}"
if minikube status | grep -q "Running"; then
    echo -e "${GREEN}✓ Minikube está corriendo${NC}"
    MINIKUBE_IP=$(minikube ip)
    echo -e "  IP: ${MINIKUBE_IP}"
else
    echo -e "${RED}✗ Minikube no está corriendo${NC}"
    exit 1
fi

# 2. Verificar contenedor Jenkins
echo -e "\n${YELLOW}2. Verificando Jenkins...${NC}"
if docker ps | grep -q jenkins; then
    echo -e "${GREEN}✓ Jenkins está corriendo${NC}"
else
    echo -e "${RED}✗ Jenkins no está corriendo${NC}"
    exit 1
fi

# 3. Verificar redes de Jenkins
echo -e "\n${YELLOW}3. Verificando redes de Jenkins...${NC}"
JENKINS_NETWORKS=$(docker inspect jenkins | jq -r '.[0].NetworkSettings.Networks | keys[]')
echo "Redes actuales: ${JENKINS_NETWORKS}"

if echo "${JENKINS_NETWORKS}" | grep -q "minikube"; then
    echo -e "${GREEN}✓ Jenkins está conectado a la red minikube${NC}"
else
    echo -e "${RED}✗ Jenkins NO está conectado a la red minikube${NC}"
    echo -e "${YELLOW}Conectando Jenkins a la red minikube...${NC}"
    docker network connect minikube jenkins
    echo -e "${GREEN}✓ Conectado${NC}"
fi

# 4. Verificar conectividad desde Jenkins
echo -e "\n${YELLOW}4. Verificando conectividad desde Jenkins...${NC}"

echo -n "  Ping a Minikube: "
if docker exec jenkins ping -c 1 -W 2 ${MINIKUBE_IP} >/dev/null 2>&1; then
    echo -e "${GREEN}✓${NC}"
else
    echo -e "${RED}✗${NC}"
fi

echo -n "  Conexión API Kubernetes: "
if docker exec jenkins curl -k -s https://${MINIKUBE_IP}:8443/version >/dev/null 2>&1; then
    echo -e "${GREEN}✓${NC}"
else
    echo -e "${RED}✗${NC}"
fi

# 5. Verificar kubeconfig
echo -e "\n${YELLOW}5. Verificando kubeconfig...${NC}"
if docker exec jenkins test -f /var/jenkins_home/kubeconfig; then
    echo -e "${GREEN}✓ Kubeconfig existe${NC}"
    
    KUBE_SERVER=$(docker exec jenkins cat /var/jenkins_home/kubeconfig | grep server: | awk '{print $2}')
    echo "  Server configurado: ${KUBE_SERVER}"
    
    if echo "${KUBE_SERVER}" | grep -q "${MINIKUBE_IP}"; then
        echo -e "${GREEN}✓ IP correcta en kubeconfig${NC}"
    else
        echo -e "${RED}✗ IP incorrecta en kubeconfig${NC}"
        echo -e "${YELLOW}Regenerando kubeconfig...${NC}"
        
        # Regenerar kubeconfig
        kubectl config view --flatten --minify > /tmp/kubeconfig-jenkins
        sed -i "s|https://127.0.0.1:[0-9]*|https://${MINIKUBE_IP}:8443|g" /tmp/kubeconfig-jenkins
        sed -i "s|https://192.168.49.2:[0-9]*|https://${MINIKUBE_IP}:8443|g" /tmp/kubeconfig-jenkins
        docker cp /tmp/kubeconfig-jenkins jenkins:/var/jenkins_home/kubeconfig
        docker exec jenkins chown jenkins:jenkins /var/jenkins_home/kubeconfig
        rm /tmp/kubeconfig-jenkins
        
        echo -e "${GREEN}✓ Kubeconfig regenerado${NC}"
    fi
else
    echo -e "${RED}✗ Kubeconfig no existe${NC}"
    echo -e "${YELLOW}Generando kubeconfig...${NC}"
    
    kubectl config view --flatten --minify > /tmp/kubeconfig-jenkins
    sed -i "s|https://127.0.0.1:[0-9]*|https://${MINIKUBE_IP}:8443|g" /tmp/kubeconfig-jenkins
    sed -i "s|https://192.168.49.2:[0-9]*|https://${MINIKUBE_IP}:8443|g" /tmp/kubeconfig-jenkins
    docker cp /tmp/kubeconfig-jenkins jenkins:/var/jenkins_home/kubeconfig
    docker exec jenkins chown jenkins:jenkins /var/jenkins_home/kubeconfig
    rm /tmp/kubeconfig-jenkins
    
    echo -e "${GREEN}✓ Kubeconfig generado${NC}"
fi

# 6. Probar kubectl desde Jenkins
echo -e "\n${YELLOW}6. Probando kubectl desde Jenkins...${NC}"
if docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig --insecure-skip-tls-verify get nodes >/dev/null 2>&1; then
    echo -e "${GREEN}✓ kubectl funciona correctamente${NC}"
    docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig --insecure-skip-tls-verify get nodes
else
    echo -e "${RED}✗ kubectl no funciona${NC}"
    docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig --insecure-skip-tls-verify get nodes 2>&1 | head -20
fi

# 7. Verificar registry secret
echo -e "\n${YELLOW}7. Verificando registry secret...${NC}"
if kubectl get secret registry-secret -n jenkins >/dev/null 2>&1; then
    echo -e "${GREEN}✓ Registry secret existe${NC}"
else
    echo -e "${RED}✗ Registry secret no existe${NC}"
    echo -e "${YELLOW}Creando registry secret...${NC}"
    
    kubectl create secret docker-registry registry-secret \
        --docker-server=host.docker.internal:5000 \
        --docker-username=dummy \
        --docker-password=dummy \
        --docker-email=dummy@example.com \
        --namespace=jenkins
    
    echo -e "${GREEN}✓ Registry secret creado${NC}"
fi

# 8. Verificar registry desde Minikube
echo -e "\n${YELLOW}8. Verificando acceso al registry desde Minikube...${NC}"
if docker exec minikube curl -s http://host.docker.internal:5000/v2/_catalog >/dev/null 2>&1; then
    echo -e "${GREEN}✓ Registry accesible desde Minikube${NC}"
    docker exec minikube curl -s http://host.docker.internal:5000/v2/_catalog | jq -r '.repositories[]' | grep petclinic
else
    echo -e "${RED}✗ Registry no accesible desde Minikube${NC}"
fi

echo -e "\n${BLUE}=== Diagnóstico completado ===${NC}"
echo -e "\n${GREEN}Recomendación: Ejecuta nuevamente el pipeline de Jenkins${NC}"
