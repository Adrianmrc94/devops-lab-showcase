#!/bin/bash

# ============================================
# Script: Configurar Proyectos en GitLab
# Propósito: Crear proyectos y subir código desde repos locales
# ============================================

set -e

# Colores
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  🦊 Configuración de Proyectos en GitLab${NC}"
echo -e "${BLUE}════════════════════════════════════════════════${NC}"
echo ""

# ============================================
# 1. Resetear contraseña de root
# ============================================
echo -e "${BLUE}[1/4]${NC} Reseteando contraseña de GitLab root..."
echo ""
echo -e "${YELLOW}⚠️  Se te pedirá ingresar una nueva contraseña${NC}"
echo -e "${YELLOW}    Sugerencia: devops123${NC}"
echo ""
read -p "Presiona Enter para continuar..."

docker exec -it gitlab gitlab-rake "gitlab:password:reset[root]"

echo ""
echo -e "${GREEN}✓${NC} Contraseña reseteada"
echo ""

# ============================================
# 2. Obtener Access Token
# ============================================
echo -e "${BLUE}[2/4]${NC} Configurando acceso API..."
echo ""
echo "Para crear proyectos automáticamente necesitamos un Access Token."
echo ""
echo "Por favor:"
echo "1. Abre http://localhost:8929 en tu navegador"
echo "2. Login: root / (tu nueva contraseña)"
echo "3. Ve a: Profile (arriba derecha) → Preferences → Access Tokens"
echo "4. Crea un token con nombre: 'setup-script'"
echo "5. Marca el scope: 'api'"
echo "6. Click 'Create personal access token'"
echo ""
read -p "Pega aquí tu Access Token: " ACCESS_TOKEN

if [ -z "$ACCESS_TOKEN" ]; then
    echo -e "${RED}✗${NC} Token vacío. Abortando."
    exit 1
fi

echo -e "${GREEN}✓${NC} Token configurado"
echo ""

# ============================================
# 3. Crear proyectos en GitLab
# ============================================
echo -e "${BLUE}[3/4]${NC} Creando proyectos en GitLab..."

# Proyecto 1: petclinic-angular
echo -n "  • Creando petclinic-angular... "
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" --request POST \
  --header "PRIVATE-TOKEN: $ACCESS_TOKEN" \
  --header "Content-Type: application/json" \
  --data '{
    "name": "petclinic-angular",
    "path": "petclinic-angular",
    "visibility": "private"
  }' \
  "http://localhost:8929/api/v4/projects")

if [ "$RESPONSE" = "201" ]; then
    echo -e "${GREEN}✓${NC}"
else
    echo -e "${YELLOW}⚠ (código $RESPONSE - puede que ya exista)${NC}"
fi

# Proyecto 2: spring-petclinic-rest
echo -n "  • Creando spring-petclinic-rest... "
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" --request POST \
  --header "PRIVATE-TOKEN: $ACCESS_TOKEN" \
  --header "Content-Type: application/json" \
  --data '{
    "name": "spring-petclinic-rest",
    "path": "spring-petclinic-rest",
    "visibility": "private"
  }' \
  "http://localhost:8929/api/v4/projects")

if [ "$RESPONSE" = "201" ]; then
    echo -e "${GREEN}✓${NC}"
else
    echo -e "${YELLOW}⚠ (código $RESPONSE - puede que ya exista)${NC}"
fi

echo ""

# ============================================
# 4. Subir código desde repos locales
# ============================================
echo -e "${BLUE}[4/4]${NC} Subiendo código a GitLab..."
echo ""

# Angular
if [ -d ~/tmp-forks/spring-petclinic-angular ]; then
    echo "  📦 Subiendo petclinic-angular..."
    cd ~/tmp-forks/spring-petclinic-angular
    
    # Configurar remote
    git remote remove origin 2>/dev/null || true
    git remote add origin http://localhost:8929/root/petclinic-angular.git
    
    # Push
    if git push -u origin main 2>&1 | grep -q "Everything up-to-date\|Successfully"; then
        echo -e "     ${GREEN}✓${NC} Código subido"
    else
        echo -e "     ${YELLOW}⚠${NC} Puede requerir credenciales. Ejecuta manualmente:"
        echo "     cd ~/tmp-forks/spring-petclinic-angular"
        echo "     git push -u origin main"
    fi
else
    echo -e "     ${RED}✗${NC} No se encontró ~/tmp-forks/spring-petclinic-angular"
fi

echo ""

# Maven
if [ -d ~/tmp-forks/spring-petclinic-rest ]; then
    echo "  📦 Subiendo spring-petclinic-rest..."
    cd ~/tmp-forks/spring-petclinic-rest
    
    # Configurar remote
    git remote remove origin 2>/dev/null || true
    git remote add origin http://localhost:8929/root/spring-petclinic-rest.git
    
    # Push
    if git push -u origin main 2>&1 | grep -q "Everything up-to-date\|Successfully"; then
        echo -e "     ${GREEN}✓${NC} Código subido"
    else
        echo -e "     ${YELLOW}⚠${NC} Puede requerir credenciales. Ejecuta manualmente:"
        echo "     cd ~/tmp-forks/spring-petclinic-rest"
        echo "     git push -u origin main"
    fi
else
    echo -e "     ${RED}✗${NC} No se encontró ~/tmp-forks/spring-petclinic-rest"
fi

echo ""
echo -e "${GREEN}════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  ✅ Configuración Completada${NC}"
echo -e "${GREEN}════════════════════════════════════════════════${NC}"
echo ""
echo "📋 Resumen:"
echo "  • GitLab: http://localhost:8929"
echo "  • Usuario: root"
echo "  • Proyectos creados: petclinic-angular, spring-petclinic-rest"
echo ""
echo "🔍 Verificar proyectos:"
echo "  docker exec gitlab gitlab-rails runner \"Project.all.each { |p| puts p.name }\""
echo ""
echo "📝 Próximo paso:"
echo "  • Verifica que Jenkins puede acceder a los repos"
echo "  • Ejecuta un build manual en Jenkins para probar"
echo ""


