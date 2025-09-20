# Django Microservice Infrastructure on AWS EKS

A complete infrastructure-as-code project that deploys a Django microservice application on AWS EKS using Terraform, Docker, and Helm.

## Architecture

This project implements a **layered infrastructure architecture** with clean separation of concerns:

```
Project/
├── 01-foundation/          # Layer 1: Basic AWS resources
│   ├── main.tf             # S3 backend + VPC
│   ├── backend.tf          # Local backend
│   ├── outputs.tf          # Foundation outputs
│   └── modules/
│       ├── s3-backend/     # S3 bucket + DynamoDB
│       └── vpc/            # VPC + subnets + IGW + NAT
├── 02-kubernetes/          # Layer 2: EKS + ECR
│   ├── main.tf             # EKS cluster + ECR
│   ├── backend.tf          # S3 backend
│   ├── outputs.tf          # Kubernetes outputs
│   └── modules/
│       ├── ecr/            # Container registry
│       └── eks/            # Kubernetes cluster + EBS CSI
├── 03-applications/        # Layer 3: Jenkins + ArgoCD + RDS + Monitoring
│   ├── main.tf             # CI/CD tools + Database + Monitoring
│   ├── backend.tf          # S3 backend
│   ├── outputs.tf          # Application outputs
│   └── modules/
│       ├── jenkins/        # Jenkins Helm chart
│       ├── argo_cd/        # ArgoCD Helm chart
│       ├── rds/            # Universal RDS module
│       └── prometheus/     # Prometheus + Grafana monitoring
├── django-app/             # Django application
│   ├── app/                # Django app code
│   ├── myproject/          # Django project settings
│   ├── templates/          # HTML templates
│   ├── Dockerfile          # Container configuration
│   └── requirements.txt    # Python dependencies
├── charts/django-app/      # Helm chart for Django
│   ├── templates/          # Kubernetes manifests
│   ├── Chart.yaml          # Helm chart metadata
│   └── values.yaml         # Default values
├── deploy.sh               # Complete deployment script
├── build-and-deploy.sh     # App-only deployment script
├── destroy.sh              # Complete destruction script
└── QUICKSTART.md           # Quick start guide
```

## Quick Start

### Prerequisites

- AWS CLI configured with appropriate permissions
- Terraform >= 1.0
- kubectl
- Docker
- Helm

### Deploy Everything

```bash
# Deploy complete infrastructure + application (auto-bootstrap included)
./deploy.sh
```

This will **automatically**:
- **Bootstrap S3 backend** (if needed)
- Deploy Foundation layer (S3, VPC, DynamoDB)
- Deploy Kubernetes layer (ECR, EKS, EBS CSI)
- Deploy Applications layer (Jenkins, ArgoCD, optional RDS database, optional monitoring)
- Deploy Django app with public AWS access

**No manual bootstrap needed!** The script handles the S3 backend setup automatically.

### Deploy Only Application (if infrastructure exists)

```bash
# Deploy only Django app
./build-and-deploy.sh
```

**When to use each script:**
- **`deploy.sh`** - Complete infrastructure setup (first time or infrastructure changes)
- **`build-and-deploy.sh`** - App updates only (faster, ~2-3 minutes vs ~15-20 minutes)

### Access Your Applications

After deployment, you'll get URLs for:
- **Django App**: http://a65d7a04ab3864121bd06664dbee827c-1250737356.us-west-2.elb.amazonaws.com (AWS LoadBalancer)
- **Jenkins**: http://a3be82e24cdaf4ab2a2bd81fd955b25b-315569344.us-west-2.elb.amazonaws.com:8080 (CI/CD)
- **ArgoCD**: http://a642e31a14d404ae8ad55a6e8cd2afae-1419820815.us-west-2.elb.amazonaws.com (GitOps)

**Credentials:**
- **Jenkins**: admin / admin123
- **ArgoCD**: admin / admin123

Or use port forwarding for local access:
```bash
# Port forward to local machine
kubectl port-forward svc/django-app 8000:80

# Visit http://localhost:8000
```

### Destroy Everything

```bash
# Destroy all infrastructure
./destroy.sh
```

## What Gets Deployed

### Infrastructure Layer 1 (Foundation)
- **S3 Bucket** - Terraform state storage
- **DynamoDB Table** - Terraform state locking
- **VPC** - Virtual Private Cloud with public/private subnets
- **Internet Gateway** - Internet access for public subnets
- **NAT Gateways** - Internet access for private subnets
- **Route Tables** - Network routing configuration

### Infrastructure Layer 2 (Kubernetes)
- **EKS Cluster** - Managed Kubernetes cluster
- **ECR Repository** - Container image registry
- **EBS CSI Driver** - Persistent volume support
- **Node Groups** - EC2 instances for workloads

### Application Layer
- **Django App** - Containerized web application with public AWS access
- **Jenkins** - CI/CD pipeline management (v2.462.3-jdk17)
- **ArgoCD** - GitOps continuous deployment
- **RDS Database** - Universal database module (Aurora or standard RDS)
- **Prometheus + Grafana** - Monitoring and visualization (optional)
- **Helm Chart** - Kubernetes deployment configuration
- **LoadBalancer Service** - AWS LoadBalancer for external access
- **Ingress** - ALB Ingress for advanced routing
- **HPA** - Horizontal Pod Autoscaler

## Key Features

### Infrastructure as Code
- **Terraform** for infrastructure provisioning
- **Layered architecture** for clean dependencies
- **Remote state** with S3 backend and DynamoDB locking
- **Modular design** for reusability

### Container Orchestration
- **Docker** for application containerization
- **Kubernetes** for container orchestration
- **Helm** for package management
- **ECR** for container registry

### Application Features
- **Django** web framework
- **Health check** endpoints
- **Auto-scaling** based on CPU/memory
- **Production-ready** configuration

## Monitoring & Management

### Check Application Status
```bash
# Check pods
kubectl get pods

# Check services
kubectl get svc

# Check ingress
kubectl get ingress

# View logs
kubectl logs -l app.kubernetes.io/name=django-app

# Check monitoring (if enabled)
kubectl get pods -n monitoring
kubectl get svc -n monitoring
```

### Scale Application
```bash
# Scale to 3 replicas
kubectl scale deployment django-app --replicas=3
```

### Update Application
```bash
# After making changes to django-app/
./build-and-deploy.sh
```

## Database Module (RDS)

The project includes a universal RDS module that can create either Aurora clusters or standard RDS instances.

### Enable Database
To deploy with a database, use these simple commands:

```bash
# Deploy with PostgreSQL database
./deploy.sh --with-database --postgres

# Deploy with MySQL database  
./deploy.sh --with-database --mysql

# Deploy with Aurora PostgreSQL cluster
./deploy.sh --with-database --aurora --postgres

# Deploy with custom password
./deploy.sh --with-database --postgres --db-password "mySecurePassword123"
```

### Database Features
- **Conditional Creation**: `use_aurora=true` creates Aurora cluster, `use_aurora=false` creates standard RDS
- **Multi-Engine Support**: PostgreSQL, MySQL
- **Auto-Configuration**: Subnet groups, security groups, parameter groups created automatically
- **Simple Setup**: Minimal variables needed for basic deployment

### Database Access
```bash
# Get database endpoint
terraform output database_endpoint

# Connect to database (example)
psql -h <endpoint> -U dbadmin -d appdb
mysql -h <endpoint> -u dbadmin -p appdb
```

## Monitoring Module (Prometheus + Grafana)

The project includes simple monitoring with Prometheus and Grafana for observing your Kubernetes cluster and applications.

### Enable Monitoring
To deploy with monitoring, use these simple commands:

```bash
# Deploy with monitoring
./deploy.sh --with-monitoring

# Deploy with database and monitoring
./deploy.sh --with-database --postgres --with-monitoring

# Deploy with custom Grafana password
./deploy.sh --with-monitoring --grafana-password "mySecurePassword123"
```

### Monitoring Features
- **Prometheus**: Collects metrics from Kubernetes cluster and applications
- **Grafana**: Provides beautiful dashboards for visualization
- **Pre-built Dashboards**: Kubernetes cluster overview, node metrics, pod status
- **LoadBalancer Access**: External access to both Prometheus and Grafana
- **Simple Setup**: One command enables complete monitoring stack

### Monitoring Access
```bash
# Get Grafana URL (after deployment)
kubectl get svc monitoring-grafana -n monitoring

# Get Prometheus URL (after deployment)
kubectl get svc monitoring-kube-prometheus-prometheus -n monitoring

# Default Grafana credentials
# Username: admin
# Password: admin123 (or your custom password)
```

### What You Can Monitor
- **Cluster Health**: CPU, memory, disk usage across nodes
- **Pod Status**: Running, pending, failed pods
- **Application Metrics**: Request rates, response times, errors
- **Resource Usage**: Per-namespace and per-pod resource consumption
- **Network Traffic**: Ingress/egress traffic patterns

## Development

### Local Development
```bash
# Run Django app locally
cd django-app
python manage.py runserver
```

### Docker Development
```bash
# Build and run locally
cd django-app
docker build -t django-app .
docker run -p 8000:8000 django-app
```

## Security

- **Private subnets** for application workloads
- **Public subnets** only for load balancers and NAT gateways
- **IAM roles** with least privilege access
- **Security groups** for network isolation
- **Encrypted storage** for S3 and EBS

## Cost Optimization

- **t3.medium** instances for cost efficiency
- **Auto-scaling** to handle varying loads
- **Spot instances** support (configurable)
- **Complete destruction** script to avoid ongoing costs

## Troubleshooting

### Common Issues

1. **AWS Credentials Not Configured**
   ```bash
   aws configure
   ```

2. **EKS Cluster Not Found**
   - Run `./deploy.sh` first to create infrastructure

3. **Docker Build Fails**
   - Check if `django-app/` directory exists
   - Ensure Docker is running

4. **kubectl Connection Fails**
   ```bash
   aws eks update-kubeconfig --region us-west-2 --name lesson-7-eks
   ```

5. **Pods Not Ready**
   ```bash
   kubectl logs -l app.kubernetes.io/name=django-app
   kubectl describe pod <pod-name>
   ```

### Useful Commands

```bash
# Check all resources
kubectl get all

# Check Helm releases
helm list

# Check EKS cluster
aws eks describe-cluster --name lesson-7-eks --region us-west-2

# Check ECR repository
aws ecr describe-repositories --repository-names lesson-7-ecr --region us-west-2
```

## CI/CD Integration

The project is designed to integrate with CI/CD tools:

- **Jenkins** - For continuous integration
- **ArgoCD** - For continuous deployment
- **GitHub Actions** - For automated testing and deployment

## Documentation
- **Terraform modules** - Well-documented infrastructure code
- **Helm charts** - Kubernetes deployment templates
- **Django app** - Standard Django documentation
