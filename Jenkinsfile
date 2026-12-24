// Checks for pull requests and for main. Nothing here deploys.
pipeline {
  agent { label 'practice' }

  stages {
    // plain: Makes sure the settings files are written correctly.
    stage('YAML') {
      steps { sh 'sh ci/yaml.sh' }
    }
    // plain: Makes sure the list of services to run makes sense.
    stage('Compose files') {
      steps { sh 'sh ci/compose.sh' }
    }
    // plain: Checks the settings of the front door that routes visitors to each service.
    stage('Gateway config') {
      steps { sh 'sh ci/gateway.sh' }
    }
    // plain: Checks the settings of the tool that keeps an eye on the machines.
    stage('Prometheus config') {
      steps { sh 'sh ci/prometheus.sh' }
    }
    // plain: Looks for mistakes in the Python code.
    stage('Python') {
      steps { sh 'sh ci/python.sh' }
    }
  }
}
