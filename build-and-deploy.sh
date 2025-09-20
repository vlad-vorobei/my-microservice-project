#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
AWS_REGION="us-west-2"
ECR_REPOSITORY="lesson-7-ecr"
EKS_CLUSTER_NAME="lesson-7-eks"
DOCKER_IMAGE_TAG="latest"

# Function to print header
print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}  Django App Build & Deploy${NC}"
    echo -e "${BLUE}================================${NC}"
}

# Function to print step
print_step() {
    echo -e "\n${PURPLE}🔧 Step $1: $2${NC}"
    echo "--------------------------------"
}

# Function to check prerequisites
check_prerequisites() {
    print_step "1" "Checking Prerequisites"
    
    # Check if EKS cluster exists
    if ! aws eks describe-cluster --name $EKS_CLUSTER_NAME --region $AWS_REGION &>/dev/null; then
        echo -e "${RED}❌ EKS cluster '$EKS_CLUSTER_NAME' not found${NC}"
        echo "Please run ./deploy.sh first to create the infrastructure"
        exit 1
    fi
    echo -e "${GREEN}✅ EKS cluster found${NC}"
    
    # Check if ECR repository exists
    if ! aws ecr describe-repositories --repository-names $ECR_REPOSITORY --region $AWS_REGION &>/dev/null; then
        echo -e "${RED}❌ ECR repository '$ECR_REPOSITORY' not found${NC}"
        echo "Please run ./deploy.sh first to create the infrastructure"
        exit 1
    fi
    echo -e "${GREEN}✅ ECR repository found${NC}"
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}❌ Docker is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ Docker found${NC}"
    
    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}❌ kubectl is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ kubectl found${NC}"
    
    # Check Helm
    if ! command -v helm &> /dev/null; then
        echo -e "${RED}❌ Helm is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ Helm found${NC}"
}

# Function to build Docker image
build_docker_image() {
    print_step "2" "Building Docker Image"
    
    echo "Building Django app Docker image..."
    docker build -t $ECR_REPOSITORY:$DOCKER_IMAGE_TAG ./django-app
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Docker image built successfully!${NC}"
    else
        echo -e "${RED}❌ Docker image build failed!${NC}"
        exit 1
    fi
}

# Function to push to ECR
push_to_ecr() {
    print_step "3" "Pushing to ECR"
    
    # Get ECR login token
    echo "Logging into ECR..."
    aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com
    
    # Tag image for ECR
    ECR_URI=$(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPOSITORY:$DOCKER_IMAGE_TAG
    docker tag $ECR_REPOSITORY:$DOCKER_IMAGE_TAG $ECR_URI
    
    # Push image to ECR
    echo "Pushing image to ECR..."
    docker push $ECR_URI
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Docker image pushed successfully!${NC}"
        echo -e "${CYAN}Image URI: $ECR_URI${NC}"
    else
        echo -e "${RED}❌ Docker image push failed!${NC}"
        exit 1
    fi
}

# Function to configure kubectl
configure_kubectl() {
    print_step "4" "Configuring kubectl"
    
    echo "Updating kubeconfig..."
    aws eks update-kubeconfig --region $AWS_REGION --name $EKS_CLUSTER_NAME
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ kubectl configured successfully!${NC}"
    else
        echo -e "${RED}❌ kubectl configuration failed!${NC}"
        exit 1
    fi
}

# Function to deploy with Helm
deploy_with_helm() {
    print_step "5" "Deploying with Helm"
    
    # Update Helm chart values with ECR URI
    ECR_URI=$(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPOSITORY:$DOCKER_IMAGE_TAG
    
    # Create values file for this deployment
    cat > charts/django-app/values-production.yaml << EOF
image:
  repository: $(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPOSITORY
  tag: "$DOCKER_IMAGE_TAG"

env:
  DEBUG: "False"
  ENVIRONMENT: "production"
  VERSION: "1.0.0"
  SECRET_KEY: "your-secret-key-here"
  ALLOWED_HOSTS: "django-app.local,localhost"

ingress:
  enabled: true
  className: "nginx"
  hosts:
    - host: django-app.local
      paths:
        - path: /
          pathType: Prefix
EOF
    
    # Deploy with Helm
    echo "Deploying Django app with Helm..."
    helm upgrade --install django-app ./charts/django-app \
        --values charts/django-app/values-production.yaml \
        --namespace default \
        --create-namespace
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Django app deployed successfully!${NC}"
    else
        echo -e "${RED}❌ Django app deployment failed!${NC}"
        exit 1
    fi
}

# Function to verify deployment
verify_deployment() {
    print_step "6" "Verifying Deployment"
    
    echo "Checking pods..."
    kubectl get pods -l app.kubernetes.io/name=django-app
    
    echo "Checking services..."
    kubectl get svc -l app.kubernetes.io/name=django-app
    
    echo "Checking ingress..."
    kubectl get ingress
    
    echo "Waiting for pods to be ready..."
    kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=django-app --timeout=300s
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ All pods are ready!${NC}"
    else
        echo -e "${YELLOW}⚠️  Some pods may not be ready yet${NC}"
    fi
}

# Function to show access information
show_access_info() {
    print_step "7" "Access Information"
    
    echo -e "${CYAN}🌐 Application Access:${NC}"
    echo "Local access: kubectl port-forward svc/django-app 8000:80"
    echo "Then visit: http://localhost:8000"
    
    echo -e "\n${CYAN}📊 Monitoring:${NC}"
    echo "Pods: kubectl get pods"
    echo "Services: kubectl get svc"
    echo "Ingress: kubectl get ingress"
    echo "Logs: kubectl logs -l app.kubernetes.io/name=django-app"
    
    echo -e "\n${CYAN}🔧 Management:${NC}"
    echo "Scale app: kubectl scale deployment django-app --replicas=3"
    echo "Update app: helm upgrade django-app ./charts/django-app"
    echo "Delete app: helm uninstall django-app"
}

# Main execution
print_header

# Check prerequisites
check_prerequisites

# Build Docker image
build_docker_image

# Push to ECR
push_to_ecr

# Configure kubectl
configure_kubectl

# Deploy with Helm
deploy_with_helm

# Verify deployment
verify_deployment

# Show access information
show_access_info

echo -e "\n${GREEN}🎉 Django app build and deployment successful!${NC}"
echo "=================================="
echo -e "${BLUE}Your Django microservice is now running on EKS!${NC}"


