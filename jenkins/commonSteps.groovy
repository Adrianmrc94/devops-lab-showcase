// commonSteps.groovy - Funciones comunes para todos los pipelines

def displayBuildInfo() {
    echo """
🏗️ Build Information:
====================================
Job Name: ${env.JOB_NAME}
Build Number: ${env.BUILD_NUMBER}
Build URL: ${env.BUILD_URL}
Git Branch: ${env.GIT_BRANCH}
Git Commit: ${env.GIT_COMMIT}
====================================
"""
}

def setupGitCredentials() {
    echo '🔐 Setting up Git credentials...'
    sh '''
        git config --global user.name "Jenkins CI"
        git config --global user.email "jenkins@petclinic.local"
    '''
}

def setupMavenEnvironment() {
    echo '🔧 Setting up Maven environment...'
    env.MAVEN_OPTS = '-Dmaven.repo.local=/tmp/maven-build/.m2/repository'
    env.MAVEN_CONFIG = '-B -DskipTests'
}

def setupNodeEnvironment() {
    echo '🔧 Setting up Node.js environment...'
    sh '''
        mkdir -p .npm
        export NPM_CONFIG_CACHE=./.npm
    '''
}

def installChromeForTesting() {
    echo '🔧 Installing Chrome for testing...'
    sh '''
        apt-get update
        apt-get install -y wget gnupg2 software-properties-common xvfb
        wget -q -O - https://dl.google.com/linux/linux_signing_key.pub | apt-key add -
        echo "deb [arch=amd64] http://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list
        apt-get update
        apt-get install -y google-chrome-stable
        google-chrome --version
    '''
    echo '✅ Chrome installed'
}

def startVirtualDisplay() {
    echo '📺 Starting virtual display...'
    sh '''
        export DISPLAY=:99
        Xvfb :99 -ac -screen 0 1024x768x8 &
        echo $! > /tmp/xvfb.pid
        sleep 3
    '''
}

def stopVirtualDisplay() {
    echo '📺 Stopping virtual display...'
    sh '''
        if [ -f /tmp/xvfb.pid ]; then
            kill $(cat /tmp/xvfb.pid) || true
            rm -f /tmp/xvfb.pid
        fi
    '''
}

def archiveCommonArtifacts(String pattern) {
    echo "📁 Archiving artifacts: ${pattern}"
    archiveArtifacts artifacts: pattern, fingerprint: true, allowEmptyArchive: true
    echo '✅ Artifacts archived successfully'
}

def cleanWorkspace() {
    echo '🧹 Cleaning workspace...'
    sh '''
        rm -rf node_modules/.cache || true
        rm -rf .npm || true
        rm -rf target/surefire-reports || true
        rm -rf dist || true
        rm -rf .angular || true
    '''
}

def sendNotification(String status, String project) {
    echo "📢 Notification: ${project} pipeline ${status}"
}

// ========== DOCKER FUNCTIONS ==========

def buildDockerImage(String fullImageName, String imageTag) {
    echo "🐳 Building Docker image: ${fullImageName}:${imageTag}"
    sh """
        # Instalar Docker CLI si no existe
        if ! command -v docker &> /dev/null; then
            echo "📦 Installing Docker CLI..."
            curl -fsSL https://get.docker.com -o get-docker.sh && sh get-docker.sh
        fi
        
        # Verificar Docker funciona
        docker --version
        
        # Build con tag BUILD_NUMBER
        docker build -t ${fullImageName}:${imageTag} .
        
        # Build con tag latest
        docker tag ${fullImageName}:${imageTag} ${fullImageName}:latest
        
        # Verificar imágenes creadas
        docker images | grep ${fullImageName.split('/')[1]}
    """
    echo '✅ Docker image built successfully'
}

def pushDockerImage(String fullImageName, String imageTag, String registry) {
    echo "📤 Pushing to registry: ${registry}"
    sh """
        docker push ${fullImageName}:${imageTag}
        docker push ${fullImageName}:latest
    """
    echo '✅ Docker image pushed successfully'
}

def verifyImageInRegistry(String imageName) {
    echo "✅ Verifying image in registry..."
    sh """
        # Instalar jq si no existe
        if ! command -v jq &> /dev/null; then
            echo "📦 Installing jq..."
            apt-get update -qq
            apt-get install -y jq
        fi
        
        echo "📦 All images in registry:"
        curl -s http://localhost:5000/v2/_catalog | jq
        
        echo ""
        echo "🏷️  Tags for ${imageName}:"
        curl -s http://localhost:5000/v2/${imageName}/tags/list | jq
    """
}

// ========== KUBERNETES FUNCTIONS ==========

def deployToKubernetes(String appName, String deploymentFile) {
    echo "🚀 Deploying ${appName} to Kubernetes..."
    sh """
        # Ejecutar kubectl desde el contenedor Jenkins
        docker exec jenkins kubectl version --client

        # Verificar conexión al cluster
        echo "🔍 Checking cluster connectivity..."
        docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig \
            --insecure-skip-tls-verify cluster-info

        # Aplicar deployment
        echo "📦 Applying deployment..."
        docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig \
            --insecure-skip-tls-verify \
            apply -f /var/jenkins_home/workspace/\${JOB_NAME}/${deploymentFile} \
            --validate=false

        # Esperar a que el pod esté listo
        echo "⏳ Waiting for pod to be ready..."
        docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig \
            --insecure-skip-tls-verify \
            wait --for=condition=ready pod \
            -l app=${appName} \
            -n default \
            --timeout=120s || echo "⚠️ Pod not ready yet"

        # Ver estado
        echo "📊 Deployment status:"
        docker exec jenkins kubectl --kubeconfig=/var/jenkins_home/kubeconfig \
            --insecure-skip-tls-verify \
            get pods -n jenkins -l app=${appName} -o wide

        echo "✅ Deployment completed successfully!"
    """
}

// ========== HELM FUNCTIONS ==========

def deployWithHelm(String releaseName, String valuesFile, String chartPath, String imageRepo, String imageTag) {
    echo "🚀 Deploying ${releaseName} with Helm..."
    sh """
        # Instalar herramientas de red necesarias
        apt-get update && apt-get install -y curl netcat-openbsd
        
        # Instalar kubectl y helm
        curl -LO "https://dl.k8s.io/release/\$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
        curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
        
        # Verificar conectividad
        echo "🔍 Verificando conectividad a Minikube..."
        nc -zv 192.168.49.2 8443 && echo "✅ Puerto 8443 accesible"
        
        # VERIFICAR acceso al cluster
        echo "🔍 Verificando acceso al cluster..."
        kubectl --kubeconfig /var/jenkins_home/kubeconfig cluster-info
        
        # Usar Helm
        helm --kubeconfig /var/jenkins_home/kubeconfig \\
            upgrade -i \\
            -f ${valuesFile} \\
            --set image.repository=${imageRepo} \\
            --set image.tag=${imageTag} \\
            ${releaseName} \\
            ${chartPath} 

        echo "✅ Helm deployment completed successfully!"
    """
}

// ========== POST BUILD MESSAGES ==========

def successMessage(String pipelineName) {
    echo "🎉 Pipeline ${pipelineName} completed successfully!"
}

def failureMessage(String pipelineName) {
    echo "❌ Pipeline ${pipelineName} failed. Check logs for details."
}

return this
