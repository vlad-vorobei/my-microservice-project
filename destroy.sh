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
CLUSTER_NAME="lesson-7-eks"
ECR_REPO_NAME="lesson-7-ecr"
S3_BUCKET_NAME="super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
DYNAMODB_TABLE="terraform-locks"

# Function to print colored output
print_status() {
    echo -e "${BLUE}$1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${CYAN}ℹ️  $1${NC}"
}

# Function to confirm action
confirm_action() {
    echo -e "${YELLOW}Are you sure you want to delete ALL AWS resources? (yes/no): ${NC}"
    read -r response
    if [[ "$response" != "yes" ]]; then
        print_warning "Operation cancelled by user"
        exit 0
    fi
}

# Function to wait for resource deletion with better error handling
wait_for_deletion() {
    local resource_type="$1"
    local resource_name="$2"
    local check_command="$3"
    local max_attempts=60  # Increased timeout
    local attempt=0
    
    print_info "Waiting for $resource_type '$resource_name' to be deleted..."
    
    while [ $attempt -lt $max_attempts ]; do
        if eval "$check_command" >/dev/null 2>&1; then
            sleep 15  # Increased sleep time
            ((attempt++))
            if [ $((attempt % 4)) -eq 0 ]; then
                print_info "Still waiting... (attempt $attempt/$max_attempts)"
            fi
        else
            print_success "$resource_type '$resource_name' deleted successfully"
            return 0
        fi
    done
    
    print_warning "$resource_type '$resource_name' deletion timeout - may still be in progress"
    return 1
}

    # Function to delete Kubernetes applications
    delete_kubernetes_apps() {
        print_status "🗑️  Deleting Kubernetes Applications"
        print_status "===================================="

        # Delete Django app
        print_info "Deleting Django app..."
        helm uninstall django-app --namespace default >/dev/null 2>&1 || true
        kubectl delete -f charts/django-app/templates/django-app-loadbalancer.yaml >/dev/null 2>&1 || true
        kubectl delete -f charts/django-app/templates/django-app-ingress.yaml >/dev/null 2>&1 || true

        # Delete Jenkins
        print_info "Deleting Jenkins..."
        helm uninstall jenkins --namespace jenkins >/dev/null 2>&1 || true

        # Delete ArgoCD
        print_info "Deleting ArgoCD..."
        helm uninstall argocd --namespace argocd >/dev/null 2>&1 || true

        # Delete Monitoring Stack (Prometheus + Grafana)
        print_info "Deleting Monitoring Stack..."
        helm uninstall monitoring --namespace monitoring >/dev/null 2>&1 || true
        
        # Clean up monitoring CRDs (Custom Resource Definitions)
        print_info "Cleaning up Prometheus CRDs..."
        kubectl delete crd alertmanagerconfigs.monitoring.coreos.com >/dev/null 2>&1 || true
        kubectl delete crd alertmanagers.monitoring.coreos.com >/dev/null 2>&1 || true
        kubectl delete crd podmonitors.monitoring.coreos.com >/dev/null 2>&1 || true
        kubectl delete crd probes.monitoring.coreos.com >/dev/null 2>&1 || true
        kubectl delete crd prometheuses.monitoring.coreos.com >/dev/null 2>&1 || true
        kubectl delete crd prometheusrules.monitoring.coreos.com >/dev/null 2>&1 || true
        kubectl delete crd servicemonitors.monitoring.coreos.com >/dev/null 2>&1 || true
        kubectl delete crd thanosrulers.monitoring.coreos.com >/dev/null 2>&1 || true
        
        # Delete specific LoadBalancer services to prevent orphaned ELBs
        print_info "Cleaning up LoadBalancer services..."
        kubectl delete svc django-app-loadbalancer -n default >/dev/null 2>&1 || true
        kubectl delete svc jenkins -n jenkins >/dev/null 2>&1 || true
        kubectl delete svc argocd-server -n argocd >/dev/null 2>&1 || true
        kubectl delete svc monitoring-grafana -n monitoring >/dev/null 2>&1 || true
        kubectl delete svc monitoring-kube-prometheus-prometheus -n monitoring >/dev/null 2>&1 || true
        
        # Clean up persistent volumes and claims
        print_info "Cleaning up persistent volumes..."
        kubectl delete pvc --all -n jenkins >/dev/null 2>&1 || true
        kubectl delete pvc --all -n argocd >/dev/null 2>&1 || true
        kubectl delete pvc --all -n monitoring >/dev/null 2>&1 || true
        kubectl delete pvc --all -n default >/dev/null 2>&1 || true
        
        # Delete namespaces (they should auto-delete, but ensure cleanup)
        print_info "Cleaning up namespaces..."
        kubectl delete namespace jenkins >/dev/null 2>&1 || true
        kubectl delete namespace argocd >/dev/null 2>&1 || true
        kubectl delete namespace monitoring >/dev/null 2>&1 || true

        print_success "Kubernetes applications deleted"
    }

    # Function to delete EKS cluster and related resources
    delete_eks_resources() {
    print_status "🗑️  Deleting EKS Cluster and Related Resources"
    print_status "=============================================="
    
    # Check if cluster exists
    if ! aws eks describe-cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" >/dev/null 2>&1; then
        print_info "EKS cluster '$CLUSTER_NAME' not found"
        return 0
    fi
    
    # Get cluster status
    cluster_status=$(aws eks describe-cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" --query 'cluster.status' --output text 2>/dev/null)
    print_info "EKS cluster status: $cluster_status"
    
    # Delete node groups
    print_info "Deleting EKS node groups..."
    nodegroups=$(aws eks list-nodegroups --cluster-name "$CLUSTER_NAME" --region "$AWS_REGION" --query 'nodegroups[]' --output text 2>/dev/null)
    
    if [ -n "$nodegroups" ]; then
        for nodegroup in $nodegroups; do
            print_info "Deleting node group: $nodegroup"
            aws eks delete-nodegroup --cluster-name "$CLUSTER_NAME" --nodegroup-name "$nodegroup" --region "$AWS_REGION" >/dev/null 2>&1
            
            # Wait for nodegroup deletion
            wait_for_deletion "Node group" "$nodegroup" "aws eks describe-nodegroup --cluster-name $CLUSTER_NAME --nodegroup-name $nodegroup --region $AWS_REGION"
        done
    else
        print_info "No node groups found"
    fi
    
    # Delete EKS cluster
    print_info "Deleting EKS cluster: $CLUSTER_NAME"
    aws eks delete-cluster --name "$CLUSTER_NAME" --region "$AWS_REGION" >/dev/null 2>&1
    
    # Wait for cluster deletion
    wait_for_deletion "EKS cluster" "$CLUSTER_NAME" "aws eks describe-cluster --name $CLUSTER_NAME --region $AWS_REGION"
}

# Function to delete RDS resources
delete_rds_resources() {
    print_status "🗑️  Deleting RDS Resources"
    print_status "========================="
    
    # Delete RDS instances with lesson7-db prefix
    rds_instances=$(aws rds describe-db-instances --region "$AWS_REGION" --query 'DBInstances[?contains(DBInstanceIdentifier, `lesson7-db`)].DBInstanceIdentifier' --output text 2>/dev/null)
    
    if [ -n "$rds_instances" ]; then
        for instance_id in $rds_instances; do
            print_info "Deleting RDS instance: $instance_id"
            aws rds delete-db-instance --db-instance-identifier "$instance_id" --skip-final-snapshot --region "$AWS_REGION" >/dev/null 2>&1
            
            # Wait for instance deletion
            wait_for_deletion "RDS instance" "$instance_id" "aws rds describe-db-instances --db-instance-identifier $instance_id --region $AWS_REGION"
        done
    else
        print_info "No RDS instances with 'lesson7-db' prefix found"
    fi
    
    # Delete Aurora clusters with lesson7-db prefix
    aurora_clusters=$(aws rds describe-db-clusters --region "$AWS_REGION" --query 'DBClusters[?contains(DBClusterIdentifier, `lesson7-db`)].DBClusterIdentifier' --output text 2>/dev/null)
    
    if [ -n "$aurora_clusters" ]; then
        for cluster_id in $aurora_clusters; do
            # Delete cluster instances first
            cluster_instances=$(aws rds describe-db-cluster-members --db-cluster-identifier "$cluster_id" --region "$AWS_REGION" --query 'DBClusterMembers[].DBInstanceIdentifier' --output text 2>/dev/null)
            
            if [ -n "$cluster_instances" ]; then
                for instance_id in $cluster_instances; do
                    print_info "Deleting Aurora instance: $instance_id"
                    aws rds delete-db-instance --db-instance-identifier "$instance_id" --region "$AWS_REGION" >/dev/null 2>&1
                done
                
                # Wait for instances to be deleted
                for instance_id in $cluster_instances; do
                    wait_for_deletion "Aurora instance" "$instance_id" "aws rds describe-db-instances --db-instance-identifier $instance_id --region $AWS_REGION"
                done
            fi
            
            # Delete cluster
            print_info "Deleting Aurora cluster: $cluster_id"
            aws rds delete-db-cluster --db-cluster-identifier "$cluster_id" --skip-final-snapshot --region "$AWS_REGION" >/dev/null 2>&1
            
            # Wait for cluster deletion
            wait_for_deletion "Aurora cluster" "$cluster_id" "aws rds describe-db-clusters --db-cluster-identifier $cluster_id --region $AWS_REGION"
        done
    else
        print_info "No Aurora clusters with 'lesson7-db' prefix found"
    fi
    
    # Delete DB subnet groups
    subnet_groups=$(aws rds describe-db-subnet-groups --region "$AWS_REGION" --query 'DBSubnetGroups[?contains(DBSubnetGroupName, `lesson7-db`)].DBSubnetGroupName' --output text 2>/dev/null)
    
    if [ -n "$subnet_groups" ]; then
        for sg_name in $subnet_groups; do
            print_info "Deleting DB subnet group: $sg_name"
            aws rds delete-db-subnet-group --db-subnet-group-name "$sg_name" --region "$AWS_REGION" >/dev/null 2>&1
        done
    fi
    
    # Delete parameter groups
    param_groups=$(aws rds describe-db-parameter-groups --region "$AWS_REGION" --query 'DBParameterGroups[?contains(DBParameterGroupName, `lesson7-db`)].DBParameterGroupName' --output text 2>/dev/null)
    
    if [ -n "$param_groups" ]; then
        for pg_name in $param_groups; do
            print_info "Deleting DB parameter group: $pg_name"
            aws rds delete-db-parameter-group --db-parameter-group-name "$pg_name" --region "$AWS_REGION" >/dev/null 2>&1
        done
    fi
    
    # Delete cluster parameter groups
    cluster_param_groups=$(aws rds describe-db-cluster-parameter-groups --region "$AWS_REGION" --query 'DBClusterParameterGroups[?contains(DBClusterParameterGroupName, `lesson7-db`)].DBClusterParameterGroupName' --output text 2>/dev/null)
    
    if [ -n "$cluster_param_groups" ]; then
        for cpg_name in $cluster_param_groups; do
            print_info "Deleting DB cluster parameter group: $cpg_name"
            aws rds delete-db-cluster-parameter-group --db-cluster-parameter-group-name "$cpg_name" --region "$AWS_REGION" >/dev/null 2>&1
        done
    fi
    
    print_success "RDS resources cleanup completed"
}

# Function to clean up orphaned AWS resources
cleanup_orphaned_resources() {
    print_status "🧹 Cleaning Up Orphaned AWS Resources"
    print_status "====================================="
    
    # Clean up orphaned EBS volumes
    print_info "Checking for orphaned EBS volumes..."
    local volumes=$(aws ec2 describe-volumes --region "$AWS_REGION" --query 'Volumes[?Tags[?Key==`Environment` && Value==`lesson-7`] && State==`available`].VolumeId' --output text 2>/dev/null)
    if [ -n "$volumes" ]; then
        for volume_id in $volumes; do
            print_info "Deleting orphaned EBS volume: $volume_id"
            aws ec2 delete-volume --volume-id "$volume_id" --region "$AWS_REGION" >/dev/null 2>&1 || true
        done
    fi
    
    # Clean up orphaned Load Balancers
    print_info "Checking for orphaned Load Balancers..."
    local albs=$(aws elbv2 describe-load-balancers --region "$AWS_REGION" --query 'LoadBalancers[?contains(LoadBalancerName, `k8s`)].LoadBalancerArn' --output text 2>/dev/null)
    if [ -n "$albs" ]; then
        for alb_arn in $albs; do
            print_info "Deleting orphaned Load Balancer: $alb_arn"
            aws elbv2 delete-load-balancer --load-balancer-arn "$alb_arn" --region "$AWS_REGION" >/dev/null 2>&1 || true
        done
        
        # Wait for ALBs to be deleted before cleaning target groups
        print_info "Waiting for Load Balancers to be deleted..."
        sleep 30
    fi
    
    # Clean up orphaned Target Groups
    print_info "Checking for orphaned Target Groups..."
    local tgs=$(aws elbv2 describe-target-groups --region "$AWS_REGION" --query 'TargetGroups[?contains(TargetGroupName, `k8s`)].TargetGroupArn' --output text 2>/dev/null)
    if [ -n "$tgs" ]; then
        for tg_arn in $tgs; do
            print_info "Deleting orphaned Target Group: $tg_arn"
            aws elbv2 delete-target-group --target-group-arn "$tg_arn" --region "$AWS_REGION" >/dev/null 2>&1 || true
        done
    fi
    
    # Clean up orphaned Security Groups (retry after other resources are deleted)
    print_info "Final security group cleanup..."
    local sgs=$(aws ec2 describe-security-groups --region "$AWS_REGION" --query 'SecurityGroups[?Tags[?Key==`Environment` && Value==`lesson-7`] && GroupName!=`default`].GroupId' --output text 2>/dev/null)
    if [ -n "$sgs" ]; then
        for sg_id in $sgs; do
            print_info "Deleting orphaned security group: $sg_id"
            aws ec2 delete-security-group --group-id "$sg_id" --region "$AWS_REGION" >/dev/null 2>&1 || true
        done
    fi
    
    print_success "Orphaned resources cleanup completed"
}

# Function to delete ECR repository
delete_ecr_resources() {
    print_status "🗑️  Deleting ECR Resources"
    print_status "=========================="
    
    # Check if ECR repo exists
    if aws ecr describe-repositories --repository-names "$ECR_REPO_NAME" --region "$AWS_REGION" >/dev/null 2>&1; then
        print_info "Deleting ECR repository: $ECR_REPO_NAME"
        aws ecr delete-repository --repository-name "$ECR_REPO_NAME" --force --region "$AWS_REGION" >/dev/null 2>&1
        print_success "ECR repository deleted"
    else
        print_info "ECR repository '$ECR_REPO_NAME' not found"
    fi
}

# Function to delete S3 bucket and DynamoDB table
delete_backend_resources() {
    print_status "🗑️  Deleting Backend Resources"
    print_status "=============================="
    
    # Delete S3 bucket
    if aws s3 ls "s3://$S3_BUCKET_NAME" >/dev/null 2>&1; then
        print_info "Deleting S3 bucket: $S3_BUCKET_NAME"
        
        # Delete all object versions
        print_info "Deleting all object versions..."
        aws s3api delete-objects --bucket "$S3_BUCKET_NAME" --delete "$(aws s3api list-object-versions --bucket "$S3_BUCKET_NAME" --query '{Objects: Versions[].{Key:Key,VersionId:VersionId}}' 2>/dev/null)" >/dev/null 2>&1
        
        # Delete all delete markers
        print_info "Deleting all delete markers..."
        aws s3api delete-objects --bucket "$S3_BUCKET_NAME" --delete "$(aws s3api list-object-versions --bucket "$S3_BUCKET_NAME" --query '{Objects: DeleteMarkers[].{Key:Key,VersionId:VersionId}}' 2>/dev/null)" >/dev/null 2>&1
        
        # Delete bucket
        aws s3 rb "s3://$S3_BUCKET_NAME" --force >/dev/null 2>&1
        print_success "S3 bucket deleted"
    else
        print_info "S3 bucket '$S3_BUCKET_NAME' not found"
    fi
    
    # Delete DynamoDB table
    if aws dynamodb describe-table --table-name "$DYNAMODB_TABLE" --region "$AWS_REGION" >/dev/null 2>&1; then
        print_info "Deleting DynamoDB table: $DYNAMODB_TABLE"
        aws dynamodb delete-table --table-name "$DYNAMODB_TABLE" --region "$AWS_REGION" >/dev/null 2>&1
        print_success "DynamoDB table deleted"
    else
        print_info "DynamoDB table '$DYNAMODB_TABLE' not found"
    fi
}

# Function to delete VPC and related resources
delete_vpc_resources() {
    print_status "🗑️  Deleting VPC Resources"
    print_status "========================="
    
    # Get all VPCs with lesson-7-vpc tag
    vpcs=$(aws ec2 describe-vpcs --region "$AWS_REGION" --query 'Vpcs[?Tags[?Key==`Name` && Value==`lesson-7-vpc`]].VpcId' --output text 2>/dev/null)
    
    if [ -z "$vpcs" ]; then
        print_info "No VPCs with 'lesson-7-vpc' tag found"
        return 0
    fi
    
    for vpc_id in $vpcs; do
        print_info "Processing VPC: $vpc_id"
        
        # Delete NAT gateways
        nat_gateways=$(aws ec2 describe-nat-gateways --region "$AWS_REGION" --filter "Name=vpc-id,Values=$vpc_id" --query 'NatGateways[?State!=`deleted`].NatGatewayId' --output text 2>/dev/null)
        if [ -n "$nat_gateways" ]; then
            for nat_gw in $nat_gateways; do
                print_info "Deleting NAT Gateway: $nat_gw"
                aws ec2 delete-nat-gateway --nat-gateway-id "$nat_gw" --region "$AWS_REGION" >/dev/null 2>&1
            done
            
            # Wait for NAT gateways to be deleted
            print_info "Waiting for NAT gateways to be deleted..."
            sleep 60
        fi
        
        # Delete Elastic IPs associated with lesson-7 project
        print_info "Checking for project Elastic IPs..."
        elastic_ips=$(aws ec2 describe-addresses --region "$AWS_REGION" --query 'Addresses[?Tags[?Key==`Environment` && Value==`lesson-7`]].AllocationId' --output text 2>/dev/null)
        if [ -n "$elastic_ips" ]; then
            for eip_id in $elastic_ips; do
                print_info "Releasing Elastic IP: $eip_id"
                aws ec2 release-address --allocation-id "$eip_id" --region "$AWS_REGION" >/dev/null 2>&1
            done
            print_success "Project Elastic IPs released"
        else
            print_info "No project Elastic IPs found"
        fi
        
        # Delete Internet Gateway
        igw_id=$(aws ec2 describe-internet-gateways --region "$AWS_REGION" --filter "Name=attachment.vpc-id,Values=$vpc_id" --query 'InternetGateways[0].InternetGatewayId' --output text 2>/dev/null)
        if [ "$igw_id" != "None" ] && [ -n "$igw_id" ]; then
            print_info "Detaching and deleting Internet Gateway: $igw_id"
            aws ec2 detach-internet-gateway --internet-gateway-id "$igw_id" --vpc-id "$vpc_id" --region "$AWS_REGION" >/dev/null 2>&1
            aws ec2 delete-internet-gateway --internet-gateway-id "$igw_id" --region "$AWS_REGION" >/dev/null 2>&1
        fi
        
        # Delete subnets
        subnets=$(aws ec2 describe-subnets --region "$AWS_REGION" --filter "Name=vpc-id,Values=$vpc_id" --query 'Subnets[].SubnetId' --output text 2>/dev/null)
        if [ -n "$subnets" ]; then
            for subnet_id in $subnets; do
                print_info "Deleting subnet: $subnet_id"
                aws ec2 delete-subnet --subnet-id "$subnet_id" --region "$AWS_REGION" >/dev/null 2>&1
            done
        fi
        
        # Delete route tables (except main)
        route_tables=$(aws ec2 describe-route-tables --region "$AWS_REGION" --filter "Name=vpc-id,Values=$vpc_id" --query 'RouteTables[?Associations[0].Main!=`true`].RouteTableId' --output text 2>/dev/null)
        if [ -n "$route_tables" ]; then
            for rt_id in $route_tables; do
                print_info "Deleting route table: $rt_id"
                aws ec2 delete-route-table --route-table-id "$rt_id" --region "$AWS_REGION" >/dev/null 2>&1
            done
        fi
        
        # Delete security groups (except default)
        security_groups=$(aws ec2 describe-security-groups --region "$AWS_REGION" --filter "Name=vpc-id,Values=$vpc_id" --query 'SecurityGroups[?GroupName!=`default`].GroupId' --output text 2>/dev/null)
        if [ -n "$security_groups" ]; then
            for sg_id in $security_groups; do
                print_info "Deleting security group: $sg_id"
                aws ec2 delete-security-group --group-id "$sg_id" --region "$AWS_REGION" >/dev/null 2>&1
            done
        fi
        
        # Delete VPC
        print_info "Deleting VPC: $vpc_id"
        aws ec2 delete-vpc --vpc-id "$vpc_id" --region "$AWS_REGION" >/dev/null 2>&1
        print_success "VPC $vpc_id deleted"
    done
}

# Function to delete IAM roles
delete_iam_resources() {
    print_status "🗑️  Deleting IAM Resources"
    print_status "=========================="
    
    # Get all IAM roles with lesson-7 prefix
    roles=$(aws iam list-roles --query 'Roles[?contains(RoleName, `lesson-7`)].RoleName' --output text 2>/dev/null)
    
    if [ -z "$roles" ]; then
        print_info "No IAM roles with 'lesson-7' prefix found"
        return 0
    fi
    
    for role_name in $roles; do
        print_info "Deleting IAM role: $role_name"
        
        # Detach policies
        policies=$(aws iam list-attached-role-policies --role-name "$role_name" --query 'AttachedPolicies[].PolicyArn' --output text 2>/dev/null)
        if [ -n "$policies" ]; then
            for policy_arn in $policies; do
                aws iam detach-role-policy --role-name "$role_name" --policy-arn "$policy_arn" >/dev/null 2>&1
            done
        fi
        
        # Delete inline policies
        inline_policies=$(aws iam list-role-policies --role-name "$role_name" --query 'PolicyNames[]' --output text 2>/dev/null)
        if [ -n "$inline_policies" ]; then
            for policy_name in $inline_policies; do
                aws iam delete-role-policy --role-name "$role_name" --policy-name "$policy_name" >/dev/null 2>&1
            done
        fi
        
        # Delete role
        aws iam delete-role --role-name "$role_name" >/dev/null 2>&1
        print_success "IAM role $role_name deleted"
    done
}

# Function to clean up local Terraform state
cleanup_local_state() {
    print_status "🗑️  Cleaning Up Local State"
    print_status "==========================="
    
    # Remove local Terraform state files
    find . -name "terraform.tfstate*" -type f -delete 2>/dev/null || true
    find . -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true
    find . -name ".terraform.lock.hcl" -type f -delete 2>/dev/null || true
    
    print_success "Local Terraform state cleaned up"
}

# Function to verify cleanup
verify_cleanup() {
    print_status "🔍 Verifying Cleanup"
    print_status "==================="
    
    local errors=0
    
    # Check EKS clusters
    local clusters=$(aws eks list-clusters --region "$AWS_REGION" --query 'clusters[]' --output text 2>/dev/null)
    if [ -n "$clusters" ]; then
        print_error "EKS clusters still exist: $clusters"
        ((errors++))
    else
        print_success "No EKS clusters found"
    fi
    
    # Check ECR repositories
    local repos=$(aws ecr describe-repositories --region "$AWS_REGION" --query 'repositories[].repositoryName' --output text 2>/dev/null)
    if [ -n "$repos" ]; then
        print_error "ECR repositories still exist: $repos"
        ((errors++))
    else
        print_success "No ECR repositories found"
    fi
    
    # Check S3 buckets
    if aws s3 ls "s3://$S3_BUCKET_NAME" >/dev/null 2>&1; then
        print_error "S3 bucket still exists: $S3_BUCKET_NAME"
        ((errors++))
    else
        print_success "S3 bucket deleted"
    fi
    
    # Check DynamoDB tables
    local tables=$(aws dynamodb list-tables --region "$AWS_REGION" --query 'TableNames[?contains(@, `terraform`)]' --output text 2>/dev/null)
    if [ -n "$tables" ]; then
        print_error "DynamoDB tables still exist: $tables"
        ((errors++))
    else
        print_success "No DynamoDB tables found"
    fi
    
    # Check VPCs
    local vpcs=$(aws ec2 describe-vpcs --region "$AWS_REGION" --query 'Vpcs[?Tags[?Key==`Name` && Value==`lesson-7-vpc`]].VpcId' --output text 2>/dev/null)
    if [ -n "$vpcs" ]; then
        print_error "VPCs still exist: $vpcs"
        ((errors++))
    else
        print_success "No VPCs found"
    fi
    
    # Check IAM roles
    local roles=$(aws iam list-roles --query 'Roles[?contains(RoleName, `lesson-7`)].RoleName' --output text 2>/dev/null)
    if [ -n "$roles" ]; then
        print_error "IAM roles still exist: $roles"
        ((errors++))
    else
        print_success "No IAM roles found"
    fi
    
    # Check Elastic IPs
    local eips=$(aws ec2 describe-addresses --region "$AWS_REGION" --query 'Addresses[?Tags[?Key==`Environment` && Value==`lesson-7`]].AllocationId' --output text 2>/dev/null)
    if [ -n "$eips" ]; then
        print_error "Elastic IPs still exist: $eips"
        ((errors++))
    else
        print_success "No project Elastic IPs found"
    fi
    
    # Check EBS volumes
    local volumes=$(aws ec2 describe-volumes --region "$AWS_REGION" --query 'Volumes[?Tags[?Key==`Environment` && Value==`lesson-7`] && State!=`deleted`].VolumeId' --output text 2>/dev/null)
    if [ -n "$volumes" ]; then
        print_error "EBS volumes still exist: $volumes"
        ((errors++))
    else
        print_success "No project EBS volumes found"
    fi
    
    # Check Load Balancers (ALB/NLB)
    local albs=$(aws elbv2 describe-load-balancers --region "$AWS_REGION" --query 'LoadBalancers[?contains(LoadBalancerName, `lesson-7`) || contains(LoadBalancerName, `k8s`)].LoadBalancerArn' --output text 2>/dev/null)
    if [ -n "$albs" ]; then
        print_error "Load Balancers still exist: $albs"
        ((errors++))
    else
        print_success "No project Load Balancers found"
    fi
    
    # Check Target Groups
    local tgs=$(aws elbv2 describe-target-groups --region "$AWS_REGION" --query 'TargetGroups[?contains(TargetGroupName, `lesson-7`) || contains(TargetGroupName, `k8s`)].TargetGroupArn' --output text 2>/dev/null)
    if [ -n "$tgs" ]; then
        print_error "Target Groups still exist: $tgs"
        ((errors++))
    else
        print_success "No project Target Groups found"
    fi
    
    if [ $errors -eq 0 ]; then
        print_success "🎉 All AWS resources have been deleted successfully!"
        return 0
    else
        print_error "❌ $errors issues found during cleanup verification"
        return 1
    fi
}

# Main execution
main() {
    echo -e "${PURPLE}================================${NC}"
    echo -e "${PURPLE}  Complete AWS Resources Cleanup${NC}"
    echo -e "${PURPLE}================================${NC}"
    echo
    
    # Confirm action
    confirm_action
    
    # Check AWS CLI
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI not found. Please install AWS CLI first."
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity >/dev/null 2>&1; then
        print_error "AWS credentials not configured. Please run 'aws configure' first."
        exit 1
    fi
    
    print_success "AWS CLI and credentials verified"
    echo
    
    # Delete resources in order
    delete_kubernetes_apps
    echo
    
    delete_rds_resources
    echo
    
    delete_eks_resources
    echo
    
    delete_ecr_resources
    echo
    
    delete_backend_resources
    echo
    
    delete_vpc_resources
    echo
    
    delete_iam_resources
    echo
    
    cleanup_local_state
    echo
    
    # Clean up any orphaned resources
    cleanup_orphaned_resources
    echo
    
    # Verify cleanup
    verify_cleanup
    
    if [ $? -eq 0 ]; then
        print_info "You can now run './deploy.sh' to start fresh"
    else
        print_warning "Some resources may still exist. Please check manually."
    fi
}

# Run main function
main "$@"