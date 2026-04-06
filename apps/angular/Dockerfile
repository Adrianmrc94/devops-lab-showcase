# ========================================
# STAGE 1: Build Angular Application
# ========================================
FROM node:18-alpine AS builder

# Metadata
LABEL maintainer="adrianmrc94@example.com"
LABEL app="petclinic-angular"
LABEL stage="builder"

# Directorio de trabajo
WORKDIR /app

# Copiar archivos de dependencias primero (optimización de cache)
COPY package.json package-lock.json ./

# Instalar dependencias
RUN npm ci --legacy-peer-deps

# Copiar código fuente
COPY . .

# Compilar aplicación para producción
RUN npm run build -- --configuration production

# ========================================
# STAGE 2: Serve with Nginx
# ========================================
FROM nginx:alpine

# Metadata
LABEL maintainer="adrianmrc94@example.com"
LABEL app="petclinic-angular"
LABEL version="1.0.0"
LABEL description="Spring PetClinic Angular Frontend"

# Copiar archivos compilados desde el stage anterior
COPY --from=builder /app/dist /usr/share/nginx/html

# Copiar configuración personalizada de nginx
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Exponer puerto 80
EXPOSE 80

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://localhost:80/ || exit 1

# Nginx inicia automáticamente con CMD por defecto
# CMD ["nginx", "-g", "daemon off;"]
