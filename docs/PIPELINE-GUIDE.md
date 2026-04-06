# 📋 Guía de Pipelines PetClinic

Esta documentación describe las pipelines de CI/CD implementadas para los proyectos PetClinic.

## 🎯 Proyectos Soportados

### 1. PetClinic Backend (Maven/Spring Boot)
- **Repositorio**: `petclinic-backend`
- **Tecnología**: Java 17 + Spring Boot + Maven
- **Pipeline**: `Jenkinsfile-petclinic-maven`
- **Tests**: 181 pruebas automatizadas
- **Artefactos**: JAR ejecutable

### 2. PetClinic Frontend (Angular)
- **Repositorio**: `petclinic-angular`
- **Tecnología**: Angular + Node.js 18
- **Pipeline**: `Jenkinsfile-petclinic-angular`
- **Tests**: 43 pruebas con Chrome Headless
- **Artefactos**: Build de producción

## 🔧 Configuración de Pipelines

### Pipeline Maven (Backend)
```groovy
// En el Jenkinsfile del proyecto backend
@Library('jenkinspipelines') _

pipeline {
    agent {
        docker {
            image 'maven:3.9.9-eclipse-temurin-17'
            args '--net devops-net -v /var/run/docker.sock:/var/run/docker.sock'
        }
    }
    // ... resto de configuración
}
```

### Pipeline Angular (Frontend)
```groovy
// En el Jenkinsfile del proyecto frontend
@Library('jenkinspipelines') _

pipeline {
    agent {
        docker {
            image 'node:18-bullseye'
            args '--net devops-net -v /var/run/docker.sock:/var/run/docker.sock'
        }
    }
    // ... resto de configuración
}
```

## 🐳 Imágenes Docker Utilizadas

### Maven Pipeline
- **Imagen**: `maven:3.9.9-eclipse-temurin-17`
- **JDK**: Eclipse Temurin 17
- **Maven**: 3.9.9
- **Red**: `devops-net`

### Angular Pipeline
- **Imagen**: `node:18-bullseye`
- **Node.js**: 18.x LTS
- **Chrome**: Stable (instalado dinámicamente)
- **Display**: Xvfb para tests headless

## ⚙️ Variables de Entorno

### Comunes
```bash
# Git configuration
GIT_USER="Jenkins CI"
GIT_EMAIL="jenkins@petclinic.local"

# Network
DOCKER_NETWORK="devops-net"
GITLAB_HOST="gitlab"
GITLAB_PORT="22"
```

### Maven Específicas
```bash
MAVEN_OPTS="-Dmaven.repo.local=/tmp/maven-build/.m2/repository"
MAVEN_CONFIG="-B -DskipTests"
```

### Angular Específicas
```bash
DISPLAY=":99"
NPM_CONFIG_CACHE="./.npm"
CHROME_BIN="/usr/bin/google-chrome"
```

## 📊 Etapas de Pipeline

### Pipeline Maven
1. **Checkout**: Clonado del código fuente
2. **Test**: Ejecución de 181 pruebas unitarias
3. **Package**: Generación del JAR ejecutable
4. **Archive**: Almacenamiento de artefactos

### Pipeline Angular
1. **Checkout**: Clonado del código fuente
2. **Install Dependencies**: `npm ci` para dependencias
3. **Setup Testing**: Instalación de Chrome + Xvfb
4. **Test**: Ejecución de 43 pruebas con Karma
5. **Build**: Compilación para producción
6. **Archive**: Almacenamiento de artefactos

## 🔍 Troubleshooting

### Errores Comunes Maven
```bash
# Error de permisos Docker
Error: Cannot run program "docker"
Solución: Verificar permisos de usuario jenkins

# Error de dependencias
Error: Could not resolve dependencies
Solución: Limpiar caché Maven local
```

### Errores Comunes Angular
```bash
# Error Chrome no encontrado
Error: No binary for Chrome browser
Solución: Verificar instalación de Chrome

# Error de display
Error: no display specified
Solución: Configurar DISPLAY=:99 y Xvfb
```

## 📈 Métricas de Éxito

### Pipeline Maven ✅
- ✅ 181/181 tests pasando
- ✅ JAR generado correctamente
- ✅ Tiempo promedio: ~3-4 minutos
- ✅ Artefactos archivados

### Pipeline Angular ✅
- ✅ 43/43 tests pasando
- ✅ Build de producción exitoso
- ✅ Tiempo promedio: ~4-5 minutos
- ✅ Chrome Headless funcional

## 🔗 Referencias

- [Jenkins Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [Docker in Pipeline](https://www.jenkins.io/doc/book/pipeline/docker/)
- [Maven in Docker](https://hub.docker.com/_/maven)
- [Node.js in Docker](https://hub.docker.com/_/node)

## 📞 Soporte

Para problemas con las pipelines, revisar:
1. Logs de Jenkins
2. Estado de GitLab
3. Conectividad de red devops-net
4. Configuración de SSH keys