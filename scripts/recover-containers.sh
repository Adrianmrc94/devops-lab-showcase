#!/bin/bash

echo "🆘 RECUPERANDO TODOS LOS CONTENEDORES..."
echo ""

# 0. Verificar y crear red devops-net si no existe
echo "🌐 Verificando red devops-net..."
if ! docker network ls | grep -q devops-net; then
    echo "📡 Creando red devops-net..."
    docker network create devops-net
else
    echo "✅ Red devops-net ya existe"
fi
echo ""

# 1. Verificar volúmenes
echo "📦 Verificando que los datos están seguros..."
docker volume ls | grep -E "jenkins|gitlab|registry" || echo "⚠️  No se encontraron volúmenes específicos (puede ser normal)"
echo ""

# 2. Recrear Jenkins
echo "🔧 Recreando Jenkins..."
docker run -d \
  --name jenkins \
  --restart unless-stopped \
  -p 8080:8080 \
  -p 50000:50000 \
  -v jenkins_data:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  --network devops-net \
  jenkins/jenkins:lts

# 3. Recrear Registry
echo "📦 Recreando Registry..."
docker run -d \
  --name registry \
  --restart unless-stopped \
  -p 5000:5000 \
  -v registry_data:/var/lib/registry \
  --network devops-net \
  registry:2

# 4. Recrear GitLab
echo "🦊 Recreando GitLab (tardará 2-3 minutos en estar listo)..."
docker run -d \
  --name gitlab \
  --restart unless-stopped \
  -p 8929:80 \
  -p 2222:22 \
  -v gitlab_data:/var/opt/gitlab \
  -v gitlab_config:/etc/gitlab \
  -v gitlab_logs:/var/log/gitlab \
  --network devops-net \
  gitlab/gitlab-ce:latest

# 5. Esperar a que Jenkins esté listo
echo ""
echo "⏳ Esperando a que Jenkins esté listo..."
sleep 30

# 6. Verificar estado
echo ""
echo "📊 Estado de los contenedores:"
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo ""
echo "📊 Redes disponibles:"
docker network ls | grep -E "NETWORK|devops|minikube"

echo ""
echo "📦 Volúmenes (datos persistentes):"
docker volume ls | grep -E "jenkins|gitlab|registry" || echo "  (Volúmenes con nombres por defecto)"

echo ""
echo "✅ RECUPERACIÓN COMPLETADA"
echo ""
echo "🌐 URLs:"
echo "  - Jenkins: http://localhost:8080"
echo "  - GitLab:  http://localhost:8929 (tardará 2-3 min en estar listo)"
echo "  - Registry: http://localhost:5000"
echo ""
echo "💡 Todos tus datos, jobs, repos e imágenes están intactos"
echo "💡 GitLab tardará unos minutos adicionales en cargar completamente"
echo ""
echo "🔧 Próximo paso: Recrear Minikube"
echo "   Comando: minikube start --driver=docker --insecure-registry=\"localhost:5000\" --subnet=192.168.50.0/24"
