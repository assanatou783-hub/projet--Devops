pipeline {
  agent any
  options { timestamps() }
  environment {
    IMAGE   = 'monapp'
    PORT    = '3000'
    VERSION = "${env.TAG_NAME ?: 'untagged'}"
  }
  stages {
    stage('Checkout') {
      steps { checkout scm }
    }
    stage('Setup') {
      steps {
        bat 'docker version'
        bat 'if not exist reports mkdir reports'
        bat 'echo Release %VERSION% - build %BUILD_NUMBER% > reports\\pipeline-report.txt'
      }
    }
    stage('Parallel runtimes') {
      parallel {
        stage('Node 18') {
          stages {
            stage('Build N18') {
              steps { bat "docker build --build-arg NODE_VERSION=18 -t %IMAGE%:%VERSION%-node18 ." }
            }
            stage('Run N18') {
              steps {
                bat "docker rm -f rel_node18 2>nul || ver > nul"
                bat "docker run -d --name rel_node18 -p 3118:%PORT% %IMAGE%:%VERSION%-node18"
                bat "ping -n 4 127.0.0.1 > nul"
              }
            }
            stage('Smoke N18') {
              steps { bat "bash scripts/smoke_test.sh http://localhost:3118/health > reports\\smoke-%VERSION%-node18.txt" }
            }
          }
        }
        stage('Node 20') {
          stages {
            stage('Build N20') {
              steps { bat "docker build --build-arg NODE_VERSION=20 -t %IMAGE%:%VERSION%-node20 ." }
            }
            stage('Run N20') {
              steps {
                bat "docker rm -f rel_node20 2>nul || ver > nul"
                bat "docker run -d --name rel_node20 -p 3120:%PORT% %IMAGE%:%VERSION%-node20"
                bat "ping -n 4 127.0.0.1 > nul"
              }
            }
            stage('Smoke N20') {
              steps { bat "bash scripts/smoke_test.sh http://localhost:3120/health > reports\\smoke-%VERSION%-node20.txt" }
            }
          }
        }
      }
    }
  }
  post {
    always {
      bat 'docker logs rel_node18 > reports\\build-%VERSION%-node18.log 2>&1 || ver > nul'
      bat 'docker logs rel_node20 > reports\\build-%VERSION%-node20.log 2>&1 || ver > nul'
      archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true, fingerprint: true
      bat 'docker rm -f rel_node18 rel_node20 2>nul || ver > nul'
    }
    success { echo "RELEASE ${env.TAG_NAME}: Passed" }
    failure { echo "RELEASE ${env.TAG_NAME}: Failed" }
  }
}