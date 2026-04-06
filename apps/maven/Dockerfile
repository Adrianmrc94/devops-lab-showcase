# ========================================
# STAGE 1: Build with Maven
# ========================================
FROM maven:3.9.9-eclipse-temurin-17 AS builder

# Metadata
LABEL maintainer="adrianmrc94@example.com"
LABEL app="petclinic-maven"
LABEL stage="builder"

# Directorio de trabajo
WORKDIR /app

# Copiar pom.xml primero (optimización de cache)
COPY pom.xml .

# Descargar dependencias (se cachea si pom.xml no cambia)
RUN mvn dependency:go-offline -B

# Copiar código fuente
COPY src ./src

# Compilar y empaquetar (sin ejecutar tests - se ejecutan en Jenkins)
RUN mvn clean package -DskipTests -B

# Verificar que el JAR se generó correctamente
RUN ls -la /app/target/*.jar

# ========================================
# STAGE 2: Runtime with JRE
# ========================================
FROM eclipse-temurin:17-jre-alpine

# Metadata
LABEL maintainer="adrianmrc94@example.com"
LABEL app="petclinic-maven"
LABEL version="1.0.0"
LABEL description="Spring PetClinic REST API"

# Directorio de trabajo
WORKDIR /app

# Copiar JAR desde stage anterior
COPY --from=builder /app/target/*.jar app.jar

# Crear usuario no-root para seguridad
RUN addgroup -S spring && adduser -S spring -G spring

# Cambiar permisos del JAR
RUN chown spring:spring app.jar

# Cambiar a usuario no-root
USER spring:spring

# Exponer puerto
EXPOSE 9966

# Variables de entorno (pueden sobrescribirse en runtime)
ENV JAVA_OPTS="-Xms256m -Xmx512m"
ENV SPRING_PROFILES_ACTIVE="h2,spring-data-jpa"

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://localhost:9966/petclinic/actuator/health || exit 1

# Comando de inicio
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar app.jar"]
