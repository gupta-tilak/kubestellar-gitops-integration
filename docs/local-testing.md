# Local Testing Guide

This guide helps you test the KubeStellar GitOps integration on your local machine.

## Prerequisites

Install the following tools:

- [Docker](https://docs.docker.com/get-docker/)
- [kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [Helm](https://helm.sh/docs/intro/install/) (for full test)

### macOS Installation

```bash
brew install kind kubectl helm
```

## Option 1: Quick Demo (Recommended for First Test)

This runs the sample app on a single kind cluster to verify the manifests work:

```bash
cd scripts
chmod +x quick-demo.sh
./quick-demo.sh
```

After completion:
1. Port-forward the service: `kubectl port-forward svc/sample-app 8888:80 -n gitops-demo`
2. Open http://localhost:8888 to see nginx welcome page

Cleanup:
```bash
kind delete cluster --name gitops-demo
```

## Option 2: Full KubeStellar Test

This creates multiple clusters simulating the full KubeStellar architecture:

```bash
cd scripts
chmod +x local-test.sh
./local-test.sh
```

This will:
1. Create 3 kind clusters (kubestellar-core, wec-east-1, wec-east-2)
2. Install KubeStellar components
3. Register WECs
4. Install ArgoCD
5. Apply sample workloads and BindingPolicy

### Validation Commands

```bash
# Check BindingPolicies
kubectl get bindingpolicies -A

# Check deployments in WDS
kubectl get deployments -n gitops-demo

# Check if workloads synced to WECs
kubectl --context kind-wec-east-1 get deployments -n gitops-demo
kubectl --context kind-wec-east-2 get deployments -n gitops-demo
```

### Access ArgoCD

```bash
# Get credentials
./local-test.sh argocd-creds

# Port-forward
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Open https://localhost:8080
```

Cleanup:
```bash
./local-test.sh cleanup
```

## Manual Testing Steps

### 1. Verify Deployment

```bash
kubectl get pods -n gitops-demo -o wide
```

### 2. Test Service

```bash
kubectl port-forward svc/sample-app 8888:80 -n gitops-demo
curl http://localhost:8888
```

### 3. Simulate GitOps Drift

```bash
# Manually scale (simulating drift)
kubectl scale deployment sample-app --replicas=1 -n gitops-demo

# With ArgoCD auto-sync, it will revert to 2 replicas
# Or manually sync: argocd app sync kubestellar-gitops-demo
```

### 4. Modify and Re-apply

Edit `apps/sample-app/deployment.yaml`, then:

```bash
kubectl apply -f apps/sample-app/deployment.yaml
```

## Troubleshooting

### Cluster Creation Fails

```bash
# Check Docker is running
docker ps

# Delete existing clusters and retry
kind delete clusters --all
```

### Deployment Not Ready

```bash
# Check pod events
kubectl describe pod -l app=sample-app -n gitops-demo

# Check logs
kubectl logs -l app=sample-app -n gitops-demo
```

### ArgoCD Connection Issues

```bash
# Restart port-forward
pkill -f "port-forward.*argocd"
kubectl port-forward svc/argocd-server -n argocd 8080:443
```
