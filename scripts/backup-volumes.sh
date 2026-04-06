#!/bin/bash
BACKUP_DIR="./backups/$(date +%Y%m%d_%H%M%S)"
mkdir -p $BACKUP_DIR

echo "📦 Iniciando backup de volumes..."

# Backup de cada volume
docker run --rm -v gitlab_data:/source -v $BACKUP_DIR:/backup alpine tar czf /backup/gitlab_data.tar.gz -C /source .
docker run --rm -v jenkins_data:/source -v $BACKUP_DIR:/backup alpine tar czf /backup/jenkins_data.tar.gz -C /source .
docker run --rm -v registry_data:/source -v $BACKUP_DIR:/backup alpine tar czf /backup/registry_data.tar.gz -C /source .

echo "✅ Backup completado en $BACKUP_DIR"
echo "Archivos creados:"
ls -lh $BACKUP_DIR/*.tar.gz
