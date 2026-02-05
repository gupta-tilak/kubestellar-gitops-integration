#!/bin/bash
set -e

# KubeStellar GitOps Integration - Local Test Script
# This script sets up a local KubeStellar environment with ArgoCD

echo "=========================================="
echo "KubeStellar GitOps Local Test Environment"
echo "=========================================="

# Check prerequisites
check_prereqs() {
    echo "Checking prerequisites..."
    for cmd in kind kubectl helm docker; do
        if ! command -v $cmd &> /dev/null; then
            echo "ERROR: $cmd is required but not installed."
            exit 1
        fi
    done
    echo "All prerequisites found."
}

# Create kind clusters
create_clusters() {
    echo ""
    echo "Creating kind clusters..."
    
    # KubeStellar Core (hosts WDS and ITS)
    if ! kind get clusters 2>/dev/null | grep -q "kubestellar-core"; then
        kind create cluster --name kubestellar-core --wait 5m
    else
        echo "Cluster kubestellar-core already exists"
    fi

    # WEC 1 - US East Production
    if ! kind get clusters 2>/dev/null | grep -q "wec-east-1"; then
        kind create cluster --name wec-east-1 --wait 5m
    else
        echo "Cluster wec-east-1 already exists"
    fi

    # WEC 2 - US East Production (second cluster)
    if ! kind get clusters 2>/dev/null | grep -q "wec-east-2"; then
        kind create cluster --name wec-east-2 --wait 5m
    else
        echo "Cluster wec-east-2 already exists"
    fi

    echo "All clusters created."
}

# Install KubeStellar
install_kubestellar() {
    echo ""
    echo "Installing KubeStellar..."
    
    kubectl config use-context kind-kubestellar-core

    # Add KubeStellar Helm repo
    helm repo add kubestellar https://kubestellar.io/helm-charts || true
    helm repo update

    # Install KubeStellar core components
    helm upgrade --install kubestellar-core kubestellar/kubestellar \
        --namespace kubestellar-system \
        --create-namespace \
        --wait \
        --timeout 10m || echo "KubeStellar helm install - check if already installed"

    echo "KubeStellar installed."
}

# Register WECs with KubeStellar
register_wecs() {
    echo ""
    echo "Registering WECs with KubeStellar..."
    
    kubectl config use-context kind-kubestellar-core

    # Create namespace for WEC kubeconfigs
    kubectl create namespace kubestellar-system --dry-run=client -o yaml | kubectl apply -f -

    # Register WEC 1
    echo "Registering wec-east-1..."
    kind get kubeconfig --name wec-east-1 > /tmp/wec-east-1.kubeconfig
    kubectl create secret generic wec-east-1-kubeconfig \
        --from-file=kubeconfig=/tmp/wec-east-1.kubeconfig \
        --namespace kubestellar-system \
        --dry-run=client -o yaml | kubectl apply -f -

    # Register WEC 2
    echo "Registering wec-east-2..."
    kind get kubeconfig --name wec-east-2 > /tmp/wec-east-2.kubeconfig
    kubectl create secret generic wec-east-2-kubeconfig \
        --from-file=kubeconfig=/tmp/wec-east-2.kubeconfig \
        --namespace kubestellar-system \
        --dry-run=client -o yaml | kubectl apply -f -

    echo "WECs registered."
}

# Install ArgoCD
install_argocd() {
    echo ""
    echo "Installing ArgoCD..."
    
    kubectl config use-context kind-kubestellar-core

    kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
    kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

    echo "Waiting for ArgoCD to be ready..."
    kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd

    echo "ArgoCD installed."
}

# Get ArgoCD credentials
get_argocd_creds() {
    echo ""
    echo "ArgoCD Credentials:"
    echo "==================="
    echo "Username: admin"
    echo -n "Password: "
    kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
    echo ""
    echo ""
    echo "To access ArgoCD UI, run:"
    echo "  kubectl port-forward svc/argocd-server -n argocd 8080:443"
    echo "  Then open: https://localhost:8080"
}

# Apply GitOps manifests
apply_gitops() {
    echo ""
    echo "Applying GitOps manifests..."
    
    kubectl config use-context kind-kubestellar-core

    # Create gitops-demo namespace
    kubectl create namespace gitops-demo --dry-run=client -o yaml | kubectl apply -f -

    # Apply sample app directly (for local testing without Git repo)
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    REPO_DIR="$(dirname "$SCRIPT_DIR")"

    echo "Applying sample workloads..."
    kubectl apply -f "$REPO_DIR/apps/sample-app/deployment.yaml"
    kubectl apply -f "$REPO_DIR/apps/sample-app/service.yaml"

    echo "Applying BindingPolicy..."
    kubectl apply -f "$REPO_DIR/policies/bindingpolicy.yaml"

    echo "GitOps manifests applied."
}

# Validate deployment
validate() {
    echo ""
    echo "=========================================="
    echo "Validation"
    echo "=========================================="
    
    kubectl config use-context kind-kubestellar-core

    echo ""
    echo "1. BindingPolicies in WDS:"
    kubectl get bindingpolicies -A 2>/dev/null || echo "   (BindingPolicy CRD not found - KubeStellar may need configuration)"

    echo ""
    echo "2. Deployments in gitops-demo namespace:"
    kubectl get deployments -n gitops-demo

    echo ""
    echo "3. Services in gitops-demo namespace:"
    kubectl get services -n gitops-demo

    echo ""
    echo "4. Pods in gitops-demo namespace:"
    kubectl get pods -n gitops-demo

    echo ""
    echo "5. Checking WEC clusters..."
    for wec in wec-east-1 wec-east-2; do
        echo ""
        echo "   $wec:"
        kubectl --context kind-$wec get deployments -n gitops-demo 2>/dev/null || echo "   (namespace or deployment not yet synced)"
    done
}

# Cleanup function
cleanup() {
    echo ""
    echo "Cleaning up..."
    kind delete cluster --name kubestellar-core 2>/dev/null || true
    kind delete cluster --name wec-east-1 2>/dev/null || true
    kind delete cluster --name wec-east-2 2>/dev/null || true
    rm -f /tmp/wec-east-1.kubeconfig /tmp/wec-east-2.kubeconfig
    echo "Cleanup complete."
}

# Main
main() {
    case "${1:-}" in
        cleanup)
            cleanup
            ;;
        validate)
            validate
            ;;
        argocd-creds)
            get_argocd_creds
            ;;
        *)
            check_prereqs
            create_clusters
            install_kubestellar
            register_wecs
            install_argocd
            apply_gitops
            get_argocd_creds
            validate
            echo ""
            echo "=========================================="
            echo "Setup Complete!"
            echo "=========================================="
            echo ""
            echo "Run './local-test.sh validate' to re-run validation"
            echo "Run './local-test.sh cleanup' to delete all clusters"
            ;;
    esac
}

main "$@"
