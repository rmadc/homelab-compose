// Checks for pull requests and for main. Nothing here deploys.
pipeline {
  agent { label 'practice' }

  stages {
    stage('YAML') {
      steps { sh 'sh ci/yaml.sh' }
    }
    stage('Compose files') {
      steps { sh 'sh ci/compose.sh' }
    }
    stage('Gateway config') {
      steps { sh 'sh ci/gateway.sh' }
    }
    stage('Prometheus config') {
      steps { sh 'sh ci/prometheus.sh' }
    }
    stage('Python') {
      steps { sh 'sh ci/python.sh' }
    }
  }
}
