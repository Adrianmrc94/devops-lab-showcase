// npmSteps.groovy - Funciones para proyectos Node.js/Angular y Maven

// ========== ANGULAR/NODE FUNCTIONS ==========

def installAngularCLI() {
    echo '🔧 Installing Angular CLI globally...'
    sh '''
        npm install -g @angular/cli@latest
        ng version
    '''
    echo '✅ Angular CLI installed'
}

def installDependencies() {
    echo '📦 Installing Node.js dependencies...'
    sh '''
        # Limpiar workspace
        rm -rf dist node_modules/.cache .angular || true
        
        # Verificar que package-lock.json existe
        if [ ! -f "package-lock.json" ]; then
            echo "⚠️  package-lock.json not found, using npm install"
            npm install
        else
            echo "✅ Using npm ci with package-lock.json"
            npm ci
        fi
        
        # Verificar instalación
        npm list --depth=0
    '''
    echo '✅ Dependencies installed successfully'
}

def buildAngularApp() {
    echo '🔧 Building Angular application...'
    sh '''
        # Build de producción CORRECTO
        ng build --configuration production
        
        # Verificar build
        ls -la dist/
    '''
    echo '✅ Build completed successfully'
}

def runAngularTests() {
    echo '🧪 Running Angular tests...'
    sh '''
        echo "🚀 Using Chrome: $CHROME_BIN"
        $CHROME_BIN --version
        
        # Ejecutar tests CORRECTO
        ng test --watch=false --browsers=ChromeHeadless --no-progress
    '''
    echo '✅ Tests completed successfully'
}

// ========== MAVEN FUNCTIONS ==========
def compileMavenProject() {
    echo '🔧 Compiling Maven project...'
    sh 'mvn compile -B -DskipTests'
    echo '✅ Compilation completed successfully'
}

def runMavenTests() {
    echo '🧪 Running tests...'
    sh 'mvn test -B'
    echo '✅ Tests completed successfully'
}

def packageMavenProject() {
    echo '📦 Packaging application...'
    sh 'mvn package -B -DskipTests'
    echo '✅ Packaging completed successfully'
    
    sh '''
        echo "📋 Listing target directory:"
        ls -la target/
        echo "🔍 Looking for JAR files:"
        find target/ -name "*.jar" -type f
    '''
}

return this

