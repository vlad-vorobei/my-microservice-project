# Simple Monitoring Setup

This project includes **Prometheus** and **Grafana** for monitoring your Kubernetes cluster and applications.

## Quick Start

### Deploy with Monitoring
```bash
# Deploy everything with monitoring
./deploy.sh --with-database --postgres --with-monitoring

# Custom Grafana password
./deploy.sh --with-monitoring --grafana-password "mySecurePassword"
```

## What You Get

### **Prometheus** (Metrics Collection)
- **Purpose**: Collects metrics from your Kubernetes cluster and applications
- **Port**: 9090
- **Access**: LoadBalancer service (gets external IP)

### **Grafana** (Visualization)
- **Purpose**: Beautiful dashboards to visualize your metrics
- **Port**: 3000
- **Username**: `admin`
- **Password**: What you set (default: `admin123`)

## Default Dashboards

Grafana comes with pre-built dashboards for:
- **Kubernetes Cluster Overview**
- **Node Metrics** (CPU, Memory, Disk)
- **Pod Metrics**
- **Deployment Status**
- **Network Traffic**

## 🔍 Access Your Monitoring

After deployment, check the URLs:
```bash
# Get Grafana URL
kubectl get svc monitoring-grafana -n monitoring

# Get Prometheus URL  
kubectl get svc monitoring-kube-prometheus-prometheus -n monitoring
```

## Using Grafana

1. **Login**: Use `admin` and your password
2. **Explore**: Click "Dashboards" → "Browse"
3. **View Metrics**: Pre-built dashboards show your cluster health
4. **Create Alerts**: Set up alerts for important metrics

## 🔧 Useful Commands

```bash
# Check monitoring pods
kubectl get pods -n monitoring

# Check monitoring services
kubectl get svc -n monitoring

# View Grafana logs
kubectl logs -l app.kubernetes.io/name=grafana -n monitoring

# View Prometheus logs
kubectl logs -l app.kubernetes.io/name=prometheus -n monitoring
```

## What to Monitor

### **Important Metrics**:
- **CPU Usage**: Keep under 80%
- **Memory Usage**: Keep under 80%
- **Pod Restarts**: Should be minimal
- **Disk Space**: Keep under 85%
- **Network Errors**: Should be low

### **Key Dashboards**:
1. **Kubernetes / Compute Resources / Cluster**
2. **Kubernetes / Compute Resources / Namespace (Pods)**
3. **Node Exporter / Nodes**

## Simple Alerts

Grafana will show warnings when:
- Pods are crashing
- Nodes are running out of resources
- Services are down

## Tips for Beginners

1. **Start Simple**: Use the default dashboards first
2. **Learn Gradually**: Explore one dashboard at a time
3. **Set Alerts**: Create alerts for critical metrics
4. **Regular Checks**: Check dashboards weekly

## Troubleshooting

### Grafana won't load?
```bash
kubectl get pods -n monitoring | grep grafana
kubectl logs -l app.kubernetes.io/name=grafana -n monitoring
```

### No metrics showing?
```bash
kubectl get pods -n monitoring | grep prometheus
kubectl logs -l app.kubernetes.io/name=prometheus -n monitoring
```

### Can't access externally?
```bash
# Check LoadBalancer status
kubectl get svc -n monitoring
# Wait 5-10 minutes for external IPs
```

