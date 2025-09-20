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
S3_BUCKET_NAME="super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
DYNAMODB_TABLE="terraform-locks"

# Database configuration (optional)
CREATE_DATABASE="false"
USE_AURORA="false"
DB_ENGINE="postgres"
DB_PASSWORD="changeme123!"

# Monitoring configuration (optional)
ENABLE_MONITORING="false"
GRAFANA_PASSWORD="admin123"

# Bootstrap configuration
BOOTSTRAP_MODE="false"

# Skip steps configuration
SKIP_STEPS=""

# Function to check if a step should be skipped
should_skip_step() {
    local step=$1
    if [[ ",$SKIP_STEPS," == *",$step,"* ]]; then
        return 0  # Skip this step
    else
        return 1  # Don't skip this step
    fi
}

# Function to check and auto-bootstrap S3 backend
auto_bootstrap_s3() {
    local bucket_name="super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
    
    print_info "Checking S3 backend status..."
    
    # Check if S3 bucket exists
    if ! aws s3 ls "s3://$bucket_name" >/dev/null 2>&1; then
        print_warning "S3 bucket doesn't exist. Auto-bootstrapping..."
        
        # Run foundation with local backend first
        cd 01-foundation || exit 1
        
        print_info "Stage 1: Creating S3 bucket with local backend"
        terraform init
        terraform plan -out=tfplan
        terraform apply tfplan
        
        print_success "S3 bucket created!"
        
        # Migrate to S3 backend
        print_info "Stage 2: Migrating to S3 backend"
        
        # Update backend configuration
        cat > backend.tf << 'EOF'
# S3 backend configuration (auto-migrated from local)
terraform {
  backend "s3" {
    bucket       = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
    key          = "01-foundation/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
EOF
        
        # Migrate state
        terraform init -migrate-state -force-copy
        
        print_success "Foundation auto-bootstrapped to S3 backend!"
        cd - >/dev/null || exit 1
        
        return 0
    fi
    
    # Check if foundation state exists in S3
    if ! aws s3 ls "s3://$bucket_name/01-foundation/terraform.tfstate" >/dev/null 2>&1; then
        print_warning "Foundation state not in S3. Auto-migrating..."
        
        cd 01-foundation || exit 1
        
        # Update backend configuration if needed
        if ! grep -q 'backend "s3"' backend.tf; then
            cat > backend.tf << 'EOF'
# S3 backend configuration (auto-migrated from local)
terraform {
  backend "s3" {
    bucket       = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
    key          = "01-foundation/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
EOF
        fi
        
        # Migrate existing local state to S3
        if [ -f "terraform.tfstate" ]; then
            terraform init -migrate-state -force-copy
        else
            terraform init
        fi
        
        print_success "Foundation state migrated to S3!"
        cd - >/dev/null || exit 1
    fi
    
    print_success "S3 backend is ready!"
    return 0
}

# Function to parse command line arguments
parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --with-database)
                CREATE_DATABASE="true"
                shift
                ;;
            --aurora)
                USE_AURORA="true"
                shift
                ;;
            --mysql)
                DB_ENGINE="mysql"
                shift
                ;;
            --postgres)
                DB_ENGINE="postgres"
                shift
                ;;
            --db-password)
                DB_PASSWORD="$2"
                shift 2
                ;;
            --with-monitoring)
                ENABLE_MONITORING="true"
                shift
                ;;
            --grafana-password)
                GRAFANA_PASSWORD="$2"
                shift 2
                ;;
            --bootstrap)
                BOOTSTRAP_MODE="true"
                shift
                ;;
            --skip)
                SKIP_STEPS="$2"
                shift 2
                ;;
            *)
                echo "Unknown option: $1"
                echo "Usage: $0 [OPTIONS]"
                echo ""
                echo "Database options:"
                echo "  --with-database     Enable database creation"
                echo "  --aurora           Use Aurora cluster (default: standard RDS)"
                echo "  --mysql            Use MySQL engine (default: postgres)"
                echo "  --postgres         Use PostgreSQL engine"
                echo "  --db-password PWD  Set database password (default: changeme123!)"
                echo ""
                echo "Monitoring options:"
                echo "  --with-monitoring   Enable Prometheus + Grafana monitoring"
                echo "  --grafana-password PWD  Set Grafana password (default: admin123)"
                echo ""
                echo "Bootstrap options:"
                echo "  --bootstrap        Manual bootstrap mode (automatic by default)"
                echo ""
                echo "Skip options:"
                echo "  --skip STEPS       Skip deployment steps (comma-separated)"
                echo "                     Available steps: foundation,kubernetes,applications"
                echo ""
                echo "Examples:"
                echo "  $0                 # Full deployment (auto-bootstrap included)"
                echo "  $0 --with-database --postgres --with-monitoring"
                echo "  $0 --with-database --with-monitoring --grafana-password mypass"
                echo "  $0 --skip foundation,kubernetes"
                echo ""
                echo "Note: S3 backend bootstrap is now AUTOMATIC! No manual steps needed."
                exit 1
                ;;
        esac
    done
}

# Function to print header
print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}  Complete Infrastructure Deployment${NC}"
    echo -e "${BLUE}================================${NC}"
    
    if [ "$CREATE_DATABASE" = "true" ]; then
        echo -e "${CYAN}📊 Database Configuration:${NC}"
        echo "  Engine: $DB_ENGINE"
        echo "  Type: $([ "$USE_AURORA" = "true" ] && echo "Aurora Cluster" || echo "Standard RDS")"
        echo "  Password: [HIDDEN]"
        echo
    fi
    
    if [ "$ENABLE_MONITORING" = "true" ]; then
        echo -e "${CYAN}📈 Monitoring Configuration:${NC}"
        echo "  Prometheus: Enabled"
        echo "  Grafana: Enabled"
        echo "  Password: [HIDDEN]"
        echo
    fi
}

# Function to print step
print_step() {
    echo -e "\n${PURPLE}🔧 Step $1: $2${NC}"
    echo "--------------------------------"
}

# Function to check prerequisites
check_prerequisites() {
    print_step "1" "Checking Prerequisites"
    
    # Check AWS CLI
    if ! command -v aws &> /dev/null; then
        echo -e "${RED}❌ AWS CLI is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ AWS CLI found${NC}"
    
    # Check Terraform
    if ! command -v terraform &> /dev/null; then
        echo -e "${RED}❌ Terraform is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ Terraform found${NC}"
    
    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}❌ kubectl is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ kubectl found${NC}"
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}❌ Docker is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ Docker found${NC}"
    
    # Check Helm
    if ! command -v helm &> /dev/null; then
        echo -e "${RED}❌ Helm is not installed${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ Helm found${NC}"
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        echo -e "${RED}❌ AWS credentials not configured${NC}"
        exit 1
    fi
    echo -e "${GREEN}✅ AWS credentials configured${NC}"
}

# Function to deploy infrastructure layer
deploy_infrastructure_layer() {
    local layer_name=$1
    local layer_path=$2
    
    print_step "2" "Deploying $layer_name"
    
    cd "$layer_path" || exit 1
    
    echo "Initializing Terraform..."
    terraform init
    
    echo "Planning deployment..."
    terraform plan -out=tfplan
    
    echo "Applying deployment..."
    terraform apply tfplan
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ $layer_name deployed successfully!${NC}"
        
        # Show outputs
        echo -e "\n${CYAN}📋 $layer_name Outputs:${NC}"
        terraform output
    else
        echo -e "${RED}❌ $layer_name deployment failed!${NC}"
        exit 1
    fi
    
    cd - || exit 1
}

# Function to build and push Docker image
build_and_push_image() {
    print_step "3" "Building and Pushing Docker Image"
    
    # Get ECR login token
    echo "Logging into ECR..."
    aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $(aws sts get-caller-identity --query Account --output text).dkr.ecr.$AWS_REGION.amazonaws.com
    
    # Build Docker image
    echo "Building Docker image..."
    docker build -t $ECR_REPOSITORY:$DOCKER_IMAGE_TAG ./django-app
    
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
        
        # Test kubectl connection
        echo "Testing kubectl connection..."
        kubectl get nodes
        
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✅ kubectl connection successful!${NC}"
        else
            echo -e "${RED}❌ kubectl connection failed!${NC}"
            exit 1
        fi
    else
        echo -e "${RED}❌ kubectl configuration failed!${NC}"
        exit 1
    fi
}

# Function to deploy Django app with Helm
deploy_django_app() {
    print_step "5" "Deploying Django Application"
    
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

# Function to create public access for Django app
create_django_public_access() {
    print_step "6" "Creating Public Access for Django App"
    
    # Create LoadBalancer service
    echo "Creating LoadBalancer service..."
    kubectl apply -f charts/django-app/templates/django-app-loadbalancer.yaml
    
    # Create Ingress for ALB
    echo "Creating Ingress for ALB..."
    kubectl apply -f charts/django-app/templates/django-app-ingress.yaml
    
    # Wait for LoadBalancer to be ready
    echo "Waiting for LoadBalancer to be ready..."
    kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=django-app --timeout=300s
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Django app public access created successfully!${NC}"
    else
        echo -e "${YELLOW}⚠️  Django app public access may still be initializing${NC}"
    fi
}

# Function to get Django app URL
get_django_url() {
    echo -e "\n${CYAN}🌐 Django App Access:${NC}"
    
    # Get LoadBalancer external IP
    EXTERNAL_IP=$(kubectl get svc django-app-loadbalancer -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
    
    if [ -n "$EXTERNAL_IP" ]; then
        echo -e "${GREEN}✅ Django app is accessible at: http://$EXTERNAL_IP${NC}"
        echo "🌐 Django App URL: http://$EXTERNAL_IP"
    else
        echo -e "${YELLOW}⚠️  LoadBalancer external IP not yet available${NC}"
        echo "Please wait a few minutes and check: kubectl get svc django-app-loadbalancer"
    fi
}

# Function to get Jenkins URL
get_jenkins_url() {
    echo -e "\n${CYAN}🔧 Jenkins Access:${NC}"
    
    # Get Jenkins service external IP
    JENKINS_IP=$(kubectl get svc jenkins -n jenkins -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
    
    if [ -n "$JENKINS_IP" ]; then
        echo -e "${GREEN}✅ Jenkins is accessible at: http://$JENKINS_IP:8080${NC}"
        echo "🔧 Jenkins URL: http://$JENKINS_IP:8080"
        echo "Username: admin"
        echo "Password: admin123"
    else
        echo -e "${YELLOW}⚠️  Jenkins LoadBalancer external IP not yet available${NC}"
        echo "Please wait a few minutes and check: kubectl get svc jenkins -n jenkins"
    fi
}

# Function to get ArgoCD URL
get_argocd_url() {
    echo -e "\n${CYAN}🚀 ArgoCD Access:${NC}"
    
    # Get ArgoCD service external IP
    ARGOCD_IP=$(kubectl get svc argocd-server -n argocd -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
    
    if [ -n "$ARGOCD_IP" ]; then
        echo -e "${GREEN}✅ ArgoCD is accessible at: http://$ARGOCD_IP${NC}"
        echo "🚀 ArgoCD URL: http://$ARGOCD_IP"
        echo "Username: admin"
        echo "Password: admin123"
    else
        echo -e "${YELLOW}⚠️  ArgoCD LoadBalancer external IP not yet available${NC}"
        echo "Please wait a few minutes and check: kubectl get svc argocd-server -n argocd"
    fi
}

# Function to get database information
get_database_info() {
    if [ "$CREATE_DATABASE" = "true" ]; then
        echo -e "\n${CYAN}🗄️  Database Access:${NC}"
        
        cd "03-applications" || return
        
        DB_ENDPOINT=$(terraform output -raw database_endpoint 2>/dev/null)
        DB_PORT=$(terraform output -raw database_port 2>/dev/null)
        DB_NAME=$(terraform output -raw database_name 2>/dev/null)
        
        if [ -n "$DB_ENDPOINT" ]; then
            echo -e "${GREEN}✅ Database created successfully!${NC}"
            echo "🗄️  Database Type: $([ "$USE_AURORA" = "true" ] && echo "Aurora Cluster" || echo "Standard RDS")"
            echo "🗄️  Engine: $DB_ENGINE"
            echo "🗄️  Endpoint: $DB_ENDPOINT"
            echo "🗄️  Port: $DB_PORT"
            echo "🗄️  Database: $DB_NAME"
            echo "🗄️  Username: dbadmin"
            echo "🗄️  Password: [Use the password you set]"
            
            if [ "$DB_ENGINE" = "postgres" ]; then
                echo -e "\n${CYAN}Connection example:${NC}"
                echo "psql -h $DB_ENDPOINT -U dbadmin -d $DB_NAME"
            else
                echo -e "\n${CYAN}Connection example:${NC}"
                echo "mysql -h $DB_ENDPOINT -u dbadmin -p $DB_NAME"
            fi
        else
            echo -e "${YELLOW}⚠️  Database endpoint not yet available${NC}"
        fi
        
        cd - >/dev/null || return
    fi
}

# Function to get monitoring information
get_monitoring_info() {
    if [ "$ENABLE_MONITORING" = "true" ]; then
        echo -e "\n${CYAN}📈 Monitoring Access:${NC}"
        
        # Get Grafana external IP
        GRAFANA_IP=$(kubectl get svc monitoring-grafana -n monitoring -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
        
        if [ -n "$GRAFANA_IP" ]; then
            echo -e "${GREEN}✅ Grafana is accessible at: http://$GRAFANA_IP:3000${NC}"
            echo "📈 Grafana URL: http://$GRAFANA_IP:3000"
            echo "Username: admin"
            echo "Password: [Use the password you set]"
        else
            echo -e "${YELLOW}⚠️  Grafana LoadBalancer external IP not yet available${NC}"
            echo "Please wait a few minutes and check: kubectl get svc monitoring-grafana -n monitoring"
        fi
        
        # Get Prometheus external IP
        PROMETHEUS_IP=$(kubectl get svc monitoring-kube-prometheus-prometheus -n monitoring -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
        
        if [ -n "$PROMETHEUS_IP" ]; then
            echo -e "${GREEN}✅ Prometheus is accessible at: http://$PROMETHEUS_IP:9090${NC}"
            echo "📊 Prometheus URL: http://$PROMETHEUS_IP:9090"
        else
            echo -e "${YELLOW}⚠️  Prometheus LoadBalancer external IP not yet available${NC}"
            echo "Please wait a few minutes and check: kubectl get svc monitoring-kube-prometheus-prometheus -n monitoring"
        fi
    fi
}

# Function to show access information
show_access_info() {
    print_step "7" "Access Information"
    
    # Show Django app URL
    get_django_url
    
    # Show Jenkins URL
    get_jenkins_url
    
    # Show ArgoCD URL
    get_argocd_url
    
    # Show database info if created
    get_database_info
    
    # Show monitoring info if enabled
    get_monitoring_info
    
    echo -e "\n${CYAN}📊 Monitoring Commands:${NC}"
    echo "Pods: kubectl get pods"
    echo "Services: kubectl get svc"
    echo "Ingress: kubectl get ingress"
    echo "Logs: kubectl logs -l app.kubernetes.io/name=django-app"
    
    echo -e "\n${CYAN}🔧 Management Commands:${NC}"
    echo "Scale app: kubectl scale deployment django-app --replicas=3"
    echo "Update app: helm upgrade django-app ./charts/django-app"
    echo "Delete app: helm uninstall django-app"
    
    echo -e "\n${CYAN}📋 Next Steps:${NC}"
    echo "1. Wait 5-10 minutes for all LoadBalancers to get external IPs"
    echo "2. Access your applications using the URLs above"
    echo "3. Check service status: kubectl get svc"
    echo "4. Check pod status: kubectl get pods"
    
    if [ "$CREATE_DATABASE" = "true" ]; then
        echo "5. Connect to your database using the credentials above"
    fi
    
    if [ "$ENABLE_MONITORING" = "true" ]; then
        echo "6. Access Grafana dashboards for monitoring and metrics"
        echo "7. Use Prometheus for advanced metrics queries"
    fi
}

# Main execution
parse_arguments "$@"

# Handle bootstrap mode (kept for manual use if needed)
if [ "$BOOTSTRAP_MODE" = "true" ]; then
    echo -e "${BLUE}🚀 Running Manual Bootstrap Mode${NC}"
    echo -e "${YELLOW}This will set up S3 backend for Terraform state management${NC}"
    echo ""
    ./bootstrap.sh
    exit 0
fi

print_header

# Check prerequisites
check_prerequisites

# Auto-bootstrap S3 backend if needed (unless foundation is skipped)
if ! should_skip_step "foundation"; then
    auto_bootstrap_s3
fi

# Deploy infrastructure layers
if ! should_skip_step "foundation"; then
    # Check if foundation was already deployed during auto-bootstrap
    if aws s3 ls "s3://super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025/01-foundation/terraform.tfstate" >/dev/null 2>&1; then
        print_success "Foundation Layer already deployed (auto-bootstrapped)"
        
        # Show outputs
        cd 01-foundation || exit 1
        echo -e "\n${CYAN}📋 Foundation Layer Outputs:${NC}"
        terraform output
        cd - >/dev/null || exit 1
    else
        deploy_infrastructure_layer "Foundation Layer" "01-foundation"
    fi
else
    echo -e "${YELLOW}⏭️  Skipping Foundation Layer deployment${NC}"
fi

if ! should_skip_step "kubernetes"; then
    deploy_infrastructure_layer "Kubernetes Layer" "02-kubernetes"
else
    echo -e "${YELLOW}⏭️  Skipping Kubernetes Layer deployment${NC}"
fi

# Deploy Applications Layer with variables
if ! should_skip_step "applications"; then
    print_step "2" "Deploying Applications Layer"

cd "03-applications" || exit 1

echo "Initializing Terraform..."
terraform init

echo "Planning deployment with variables..."
terraform plan \
    -var="jenkins_admin_password=admin123" \
    -var="argocd_admin_password=admin123" \
    -var="github_repo_url=https://github.com/vlad-vorobei/my-microservice-project" \
    -var="create_database=$CREATE_DATABASE" \
    -var="use_aurora=$USE_AURORA" \
    -var="db_engine=$DB_ENGINE" \
    -var="db_password=$DB_PASSWORD" \
    -var="enable_monitoring=$ENABLE_MONITORING" \
    -var="grafana_admin_password=$GRAFANA_PASSWORD" \
    -out=tfplan

echo "Applying deployment..."
terraform apply tfplan

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Applications Layer deployed successfully!${NC}"
    
    # Show outputs
    echo -e "\n${CYAN}📋 Applications Layer Outputs:${NC}"
    terraform output
else
    echo -e "${RED}❌ Applications Layer deployment failed!${NC}"
    exit 1
fi

cd - || exit 1
else
    echo -e "${YELLOW}⏭️  Skipping Applications Layer deployment${NC}"
fi

# Build and push Docker image
build_and_push_image

# Configure kubectl
configure_kubectl

# Deploy Django app
deploy_django_app

# Create public access for Django app
create_django_public_access

# Verify deployment
verify_deployment

# Show access information
show_access_info

echo -e "\n${GREEN}🎉 Complete deployment successful!${NC}"
echo "=================================="
echo -e "${BLUE}Your complete microservice infrastructure is now running on EKS!${NC}"