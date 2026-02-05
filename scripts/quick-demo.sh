#!/bin/bash
set -e

# Quick Demo - Simplified local test without full KubeStellar
# Uses a single kind cluster to demonstrate GitOps flow

echo "=========================================="
echo "KubeStellar GitOps Quick Demo"
echo "=========================================="
echo "This demo uses a single kind cluster to simulate WDS"
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

# Check prerequisites
for cmd in kind kubectl; do
    if ! command -v $cmd &> /dev/null; then
        echo "ERROR: $cmd is required but not installed."
        exit 1
    fi
done

# Create cluster
if ! kind get clusters 2>/dev/null | grep -q "gitops-demo"; then
    echo "Creating kind cluster 'gitops-demo'..."
    kind create cluster --name gitops-demo --wait 5m
else
    echo "Cluster 'gitops-demo' already exists"
fi

kubectl config use-context kind-gitops-demo

# Create namespace
echo ""
echo "Creating namespace 'gitops-demo'..."
kubectl create namespace gitops-demo --dry-run=client -o yaml | kubectl apply -f -

# Apply sample app
echo ""
echo "Deploying sample application..."
kubectl apply -f "$REPO_DIR/apps/sample-app/deployment.yaml"
kubectl apply -f "$REPO_DIR/apps/sample-app/service.yaml"

# Wait for deployment
echo ""
echo "Waiting for deployment to be ready..."
kubectl wait --for=condition=available --timeout=120s deployment/sample-app -n gitops-demo

# Show status
echo ""
echo "=========================================="
echo "Demo Status"
echo "=========================================="
echo ""
echo "Deployment:"
kubectl get deployment sample-app -n gitops-demo

echo ""
echo "Pods:"
kubectl get pods -n gitops-demo

echo ""
echo "Service:"
kubectl get service sample-app -n gitops-demo

echo ""
echo "=========================================="
echo "Test the application"
echo "=========================================="
echo ""
echo "Run: kubectl port-forward svc/sample-app 8888:80 -n gitops-demo"
echo "Then open: http://localhost:8888"
echo ""
echo "To cleanup: kind delete cluster --name gitops-demo"
