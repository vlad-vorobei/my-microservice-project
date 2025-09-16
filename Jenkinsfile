pipeline {
  agent {
    kubernetes {
      yaml """
apiVersion: v1
kind: Pod
metadata:
  labels:
    some-label: jenkins-kaniko
spec:
  serviceAccountName: jenkins-sa   # повинен мати IAM роль з правами на ECR
  containers:
    - name: kaniko
      image: gcr.io/kaniko-project/executor:v1.16.0-debug
      imagePullPolicy: Always
      command:
        - sleep
      args:
        - 99d
"""
    }
  }

  environment {
    AWS_REGION   = "us-west-2"
    ECR_REGISTRY = "123456789012.dkr.ecr.us-west-2.amazonaws.com"
    IMAGE_NAME   = "lesson-5-ecr"
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
        script {
          env.GIT_HASH = sh(
            script: "git rev-parse --short HEAD",
            returnStdout: true
          ).trim()

          env.IMAGE_TAG = "${BUILD_NUMBER}-${GIT_HASH}"

          echo "Image tag: ${IMAGE_TAG}"
        }
      }
    }

    stage('Build & Push with Kaniko') {
      steps {
        container('kaniko') {
          sh """
            /kaniko/executor \
              --context `pwd` \
              --dockerfile `pwd`/Dockerfile \
              --destination=$ECR_REGISTRY/$IMAGE_NAME:$IMAGE_TAG \
              --destination=$ECR_REGISTRY/$IMAGE_NAME:latest \
              --cache=true
          """
        }
      }
    }

    stage('Update Helm Chart') {
      steps {
        sh """
          sed -i 's|tag: .*|tag: "$IMAGE_TAG"|g' charts/django-app/values.yaml
          echo "Updated values.yaml:"
          cat charts/django-app/values.yaml
        """
      }
    }

    stage('Commit & Push Helm Changes') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'github-credentials', usernameVariable: 'GIT_USERNAME', passwordVariable: 'GIT_PASSWORD')]) {
          sh """
            git config user.email "jenkins@ci.local"
            git config user.name "Jenkins CI"
            git add charts/django-app/values.yaml
            git commit -m "Update image tag to $IMAGE_TAG" || echo "No changes to commit"
            git push https://\${GIT_USERNAME}:\${GIT_PASSWORD}@github.com/your-org/your-repo.git main
          """
        }
      }
    }
  }

  post {
    success {
      echo "✅ Successfully built and pushed: $ECR_REGISTRY/$IMAGE_NAME:$IMAGE_TAG"
    }
    failure {
      echo "❌ Pipeline failed!"
    }
  }
}
