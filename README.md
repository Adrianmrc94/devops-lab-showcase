# DevOps Local Lab Showcase

Laboratorio DevOps completo montado en local para practicar un flujo real de CI/CD con contenedores, pipelines y despliegue en Kubernetes.

## Objetivo

Demostrar, de forma practica, una arquitectura DevOps end-to-end en entorno local:

- Integracion continua con Jenkins
- Gestion de codigo con GitLab/GitHub
- Construccion y publicacion de imagenes Docker
- Despliegue en Kubernetes (Minikube)
- Operacion diaria y recuperacion ante desastres con scripts

## Stack Tecnico

- Docker / Docker Desktop
- Jenkins (Pipelines)
- GitLab CE (entorno local)
- Kubernetes (Minikube + kubectl)
- NGINX Ingress
- Angular (frontend) + Spring Boot/Maven (backend)

## Arquitectura (Resumen)

1. Commit en repositorio
2. Jenkins ejecuta pipeline por aplicacion
3. Build + tests + empaquetado
4. Docker build + push a registry local
5. Deploy en Kubernetes
6. Verificacion de pods/servicios

## Que Incluye Este Repositorio

- Pipelines Jenkins reutilizables
- Shared steps para estandarizar builds
- Manifiestos Kubernetes de despliegue/ingress
- Dockerfiles de frontend y backend
- Scripts operativos para:
  - arranque/parada de servicios
  - mantenimiento
  - troubleshooting
  - recuperacion del entorno

## Estructura

- `jenkins/`
  - Jenkinsfiles de Angular/Maven
  - plantilla de Jenkinsfile
  - steps compartidos (`commonSteps`, `npmSteps`)
- `kubernetes/`
  - despliegue Angular
  - despliegue Maven
  - ingress backend
- `apps/`
  - `angular/`: Dockerfile + Jenkinsfile
  - `maven/`: Dockerfile + Jenkinsfile + compose
- `scripts/`
  - scripts diarios
  - scripts de mantenimiento
  - scripts de troubleshooting
- `docs/`
  - guia de pipelines

## Resultados Alcanzados

- Pipeline CI/CD funcional para frontend y backend
- Ejecucion de tests automatizados en pipeline
- Build y versionado de imagenes Docker
- Publicacion en registry y despliegue en K8s
- Automatizacion operativa mediante scripts shell
- Recuperacion del entorno documentada y validada

## Ejecucion Rapida

### 1) Setup base del entorno

```bash
bash scripts/1-setup-devops.sh
```

### 2) Arrancar frontend/backend

```bash
bash scripts/2-start-angular.sh
bash scripts/4-start-maven.sh
```

### 3) Parar servicios

```bash
bash scripts/3-stop-angular.sh
bash scripts/5-stop-maven.sh
# o todo:
bash scripts/stop-all.sh
```

## Scripts Utiles

- `scripts/diagnose-jenkins-k8s.sh`: diagnostico Jenkins + Kubernetes
- `scripts/recover-containers.sh`: recuperacion de contenedores base
- `scripts/reset-minikube.sh`: reseteo de cluster local
- `scripts/backup-volumes.sh`: backup de volumenes criticos

## Seguridad y Buenas Practicas

Este repositorio excluye intencionadamente:

- Backups pesados
- Artefactos de build (`target`, `dist`, `node_modules`, etc.)
- Credenciales/secrets
- Ficheros locales de IDE/sistema

