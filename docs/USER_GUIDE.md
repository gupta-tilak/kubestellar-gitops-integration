# KubeStellar GitOps Integration - User Guide

## Table of Contents

1. [Introduction](#introduction)
2. [What This Integration Solves](#what-this-integration-solves)
3. [Architecture Overview](#architecture-overview)
4. [Prerequisites](#prerequisites)
5. [Quick Start](#quick-start)
6. [Deploying Your Own Application](#deploying-your-own-application)
7. [Working with BindingPolicies](#working-with-bindingpolicies)
8. [ArgoCD Configuration](#argocd-configuration)
9. [Flux Configuration](#flux-configuration)
10. [Validation and Monitoring](#validation-and-monitoring)
11. [Advanced Use Cases](#advanced-use-cases)
12. [Troubleshooting](#troubleshooting)
13. [FAQ](#faq)
14. [Reference](#reference)

---

## Introduction

### What is KubeStellar?

KubeStellar is a multi-cluster Kubernetes orchestration system that enables you to define workloads once and deploy them across multiple clusters automatically. It provides:

- **Workload Definition Space (WDS)**: A Kubernetes-compatible API server where you apply workloads and policies
- **Inventory and Transport Space (ITS)**: Tracks available clusters and their metadata
- **Workload Execution Clusters (WECs)**: The actual Kubernetes clusters where your workloads run
- **BindingPolicy**: Declarative policies that determine which workloads go to which clusters

### What is This Integration?

This integration enables a **pure GitOps workflow** for KubeStellar. It allows you to use standard GitOps tools (ArgoCD or Flux) to manage multi-cluster deployments without any custom plugins or modifications to your GitOps tooling.

**Key Principle**: Git is the single source of truth. GitOps tools apply manifests to KubeStellar's WDS, which then handles the complexity of multi-cluster distribution.

---

## What This Integration Solves

### The Multi-Cluster GitOps Challenge

Traditional GitOps approaches face several challenges when scaling to multiple clusters:

| Challenge | Traditional Approach | KubeStellar GitOps Solution |
|-----------|---------------------|----------------------------|
| **Cluster proliferation** | Separate ArgoCD Applications per cluster | Single Application targets WDS; BindingPolicy handles distribution |
| **Cluster-specific configs** | Complex Kustomize overlays or Helm values per cluster | Label-based selection; clusters self-identify |
| **Adding new clusters** | Update Git repo, create new ArgoCD apps | Add cluster to ITS with labels; automatic distribution |
| **Removing clusters** | Manual cleanup of apps and configs | Remove cluster from ITS; automatic cleanup |
| **Drift detection** | Per-cluster monitoring | Aggregated status in WDS |

### Benefits of This Integration

1. **Simplified Repository Structure**: One set of manifests instead of per-cluster copies
2. **Dynamic Cluster Targeting**: Add/remove clusters without changing Git
3. **Native GitOps Tools**: No custom plugins for ArgoCD or Flux
4. **Centralized Visibility**: Aggregated status in WDS visible to GitOps tools
5. **Separation of Concerns**: Developers define workloads; platform teams define placement policies

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              Git Repository                                  │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐                      │
│  │ Workloads   │  │ Policies    │  │ GitOps Configs  │                      │
│  │ (K8s YAML)  │  │ (Binding)   │  │ (ArgoCD/Flux)   │                      │
│  └─────────────┘  └─────────────┘  └─────────────────┘                      │
└───────────────────────────────┬─────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                         GitOps Controller                                    │
│                    (ArgoCD or Flux)                                          │
│                         │                                                    │
│            Syncs manifests to WDS                                            │
└───────────────────────────────┬─────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                    KubeStellar WDS                                           │
│  ┌─────────────┐  ┌─────────────────┐  ┌──────────────┐                     │
│  │ Workloads   │  │ BindingPolicies │  │ Status Agg.  │                     │
│  │ (stored)    │  │ (evaluated)     │  │ (from WECs)  │                     │
│  └─────────────┘  └─────────────────┘  └──────────────┘                     │
└───────────────────────────────┬─────────────────────────────────────────────┘
                                │
                    ┌───────────┼───────────┐
                    │           │           │
                    ▼           ▼           ▼
            ┌───────────┐ ┌───────────┐ ┌───────────┐
            │  WEC 1    │ │  WEC 2    │ │  WEC 3    │
            │ region:   │ │ region:   │ │ region:   │
            │ us-east   │ │ us-east   │ │ eu-west   │
            │ env: prod │ │ env: prod │ │ env: prod │
            └───────────┘ └───────────┘ └───────────┘
```

### Data Flow

1. **Developer** commits workloads and BindingPolicies to Git
2. **GitOps controller** detects changes and syncs to WDS
3. **WDS** stores workloads and evaluates BindingPolicies
4. **KubeStellar** matches clusters in ITS based on policy labels
5. **Workloads** are distributed to matching WECs
6. **Status** aggregates back to WDS
7. **GitOps controller** sees consolidated status

---

## Prerequisites

### Required Tools

| Tool | Version | Purpose | Installation |
|------|---------|---------|--------------|
| kubectl | v1.28+ | Kubernetes CLI | `brew install kubectl` |
| kind | v0.20+ | Local clusters | `brew install kind` |
| Docker | v24+ | Container runtime | [Docker Desktop](https://docker.com/products/docker-desktop) |
| Helm | v3.12+ | Package manager | `brew install helm` |
| Git | v2.40+ | Version control | `brew install git` |

### Optional Tools

| Tool | Purpose | Installation |
|------|---------|--------------|
| argocd CLI | ArgoCD management | `brew install argocd` |
| flux CLI | Flux management | `brew install fluxcd/tap/flux` |

### KubeStellar Installation

This guide assumes KubeStellar is already installed. If not, follow the [official KubeStellar installation guide](https://docs.kubestellar.io/).

---

## Quick Start

### Step 1: Clone This Repository

```bash
git clone https://github.com/your-org/kubestellar-gitops-integration.git
cd kubestellar-gitops-integration
```

### Step 2: Run the Local Demo

```bash
# Make scripts executable
chmod +x scripts/*.sh

# Run quick demo (single cluster, no KubeStellar required)
./scripts/quick-demo.sh
```

### Step 3: Verify Deployment

```bash
# Check pods
kubectl get pods -n gitops-demo

# Access the sample app
kubectl port-forward svc/sample-app 8888:80 -n gitops-demo

# Open http://localhost:8888 in your browser
```

### Step 4: Cleanup

```bash
kind delete cluster --name gitops-demo
```

---

## Deploying Your Own Application

### Step 1: Create Application Manifests

Create a directory for your application under `apps/`:

```bash
mkdir -p apps/my-app
```

Create your Kubernetes manifests:

**apps/my-app/deployment.yaml**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
  namespace: my-namespace
  labels:
    app: my-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
        - name: my-app
          image: my-registry/my-app:v1.0.0
          ports:
            - containerPort: 8080
          resources:
            requests:
              cpu: 100m
              memory: 128Mi
            limits:
              cpu: 500m
              memory: 256Mi
          env:
            - name: APP_ENV
              value: production
```

**apps/my-app/service.yaml**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-app
  namespace: my-namespace
spec:
  selector:
    app: my-app
  ports:
    - name: http
      port: 80
      targetPort: 8080
  type: ClusterIP
```

**apps/my-app/kustomization.yaml**
```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: my-namespace
resources:
  - deployment.yaml
  - service.yaml
```

### Step 2: Create a BindingPolicy

Create a BindingPolicy to define where your app should run:

**policies/my-app-binding.yaml**
```yaml
apiVersion: control.kubestellar.io/v1alpha1
kind: BindingPolicy
metadata:
  name: my-app-binding
spec:
  clusterSelector:
    matchLabels:
      env: production
      tier: frontend
  downsync:
    - apiGroup: "*"
      resources:
        - "*"
      namespaces:
        - my-namespace
```

### Step 3: Update Kustomization to Include Policy

**apps/my-app/kustomization.yaml**
```yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: my-namespace
resources:
  - deployment.yaml
  - service.yaml
  - ../../policies/my-app-binding.yaml
```

### Step 4: Configure GitOps Controller

#### For ArgoCD

**argocd/my-app-application.yaml**
```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: my-app
  namespace: argocd
spec:
  project: default
  destination:
    server: https://YOUR_WDS_API_SERVER
    namespace: my-namespace
  source:
    repoURL: https://github.com/your-org/kubestellar-gitops-integration.git
    targetRevision: main
    path: apps/my-app
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
```

#### For Flux

**flux/my-app-kustomization.yaml**
```yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: my-app
  namespace: flux-system
spec:
  interval: 5m
  prune: true
  targetNamespace: my-namespace
  sourceRef:
    kind: GitRepository
    name: kubestellar-gitops
  path: ./apps/my-app
  kubeConfig:
    secretRef:
      name: wds-kubeconfig
```

### Step 5: Commit and Push

```bash
git add apps/my-app policies/my-app-binding.yaml
git commit -m "Add my-app with production binding policy"
git push origin main
```

### Step 6: Verify Deployment

```bash
# Check BindingPolicy
kubectl get bindingpolicy my-app-binding -o yaml

# Check deployment in WDS
kubectl get deployment my-app -n my-namespace

# Check which clusters received the workload
kubectl get bindings
```

---

## Working with BindingPolicies

### BindingPolicy Anatomy

```yaml
apiVersion: control.kubestellar.io/v1alpha1
kind: BindingPolicy
metadata:
  name: policy-name
spec:
  # Which clusters to target
  clusterSelector:
    matchLabels:
      key: value
    matchExpressions:
      - key: region
        operator: In
        values: [us-east, us-west]
  
  # What resources to sync
  downsync:
    - apiGroup: apps
      resources:
        - deployments
        - statefulsets
      namespaces:
        - namespace-a
        - namespace-b
```

### Common Patterns

#### Pattern 1: All Production Clusters

```yaml
spec:
  clusterSelector:
    matchLabels:
      env: production
```

#### Pattern 2: Specific Region

```yaml
spec:
  clusterSelector:
    matchLabels:
      region: us-east
      env: production
```

#### Pattern 3: Multiple Regions (Expression)

```yaml
spec:
  clusterSelector:
    matchExpressions:
      - key: region
        operator: In
        values:
          - us-east
          - us-west
          - eu-west
```

#### Pattern 4: Exclude Specific Clusters

```yaml
spec:
  clusterSelector:
    matchExpressions:
      - key: env
        operator: In
        values: [production]
      - key: maintenance
        operator: NotIn
        values: ["true"]
```

#### Pattern 5: All Resources in Namespace

```yaml
spec:
  downsync:
    - apiGroup: "*"
      resources:
        - "*"
      namespaces:
        - my-namespace
```

#### Pattern 6: Specific Resource Types Only

```yaml
spec:
  downsync:
    - apiGroup: apps
      resources:
        - deployments
      namespaces:
        - my-namespace
    - apiGroup: ""
      resources:
        - services
        - configmaps
        - secrets
      namespaces:
        - my-namespace
```

### Cluster Labeling Strategy

Recommended labels for WECs:

| Label | Example Values | Purpose |
|-------|---------------|---------|
| `env` | production, staging, dev | Environment type |
| `region` | us-east, us-west, eu-west | Geographic region |
| `tier` | frontend, backend, data | Application tier |
| `cloud` | aws, gcp, azure, onprem | Cloud provider |
| `cost-center` | engineering, marketing | Billing allocation |

---

## ArgoCD Configuration

### Registering WDS as a Cluster

```bash
# Get WDS kubeconfig
kubectl config view --minify --raw > wds.kubeconfig

# Add to ArgoCD
argocd cluster add <WDS_CONTEXT_NAME> --kubeconfig wds.kubeconfig
```

### Project Configuration

Create an AppProject for KubeStellar workloads:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: AppProject
metadata:
  name: kubestellar
  namespace: argocd
spec:
  description: KubeStellar WDS workloads
  
  # Allowed source repos
  sourceRepos:
    - https://github.com/your-org/*
  
  # Allowed destinations (WDS only)
  destinations:
    - server: https://WDS_API_SERVER
      namespace: '*'
  
  # Allow all cluster-scoped resources
  clusterResourceWhitelist:
    - group: '*'
      kind: '*'
  
  # Allow all namespaced resources
  namespaceResourceWhitelist:
    - group: '*'
      kind: '*'
```

### Application Health Checks

ArgoCD will show workload health based on WDS status. Custom health checks for KubeStellar resources:

```yaml
# In argocd-cm ConfigMap
data:
  resource.customizations.health.control.kubestellar.io_BindingPolicy: |
    hs = {}
    if obj.status ~= nil then
      if obj.status.phase == "Bound" then
        hs.status = "Healthy"
        hs.message = "Policy is bound to clusters"
      elseif obj.status.phase == "Pending" then
        hs.status = "Progressing"
        hs.message = "Waiting for cluster matching"
      else
        hs.status = "Degraded"
        hs.message = obj.status.message
      end
    else
      hs.status = "Progressing"
      hs.message = "Waiting for status"
    end
    return hs
```

---

## Flux Configuration

### WDS Kubeconfig Secret

```bash
# Create secret from WDS kubeconfig
kubectl -n flux-system create secret generic wds-kubeconfig \
  --from-file=value=wds.kubeconfig
```

### GitRepository Setup

```yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: kubestellar-gitops
  namespace: flux-system
spec:
  interval: 1m
  url: https://github.com/your-org/kubestellar-gitops-integration.git
  ref:
    branch: main
  secretRef:
    name: git-credentials  # If private repo
```

### Multi-App Kustomization

Deploy multiple apps with dependencies:

```yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: infrastructure
  namespace: flux-system
spec:
  interval: 10m
  path: ./infrastructure
  sourceRef:
    kind: GitRepository
    name: kubestellar-gitops
  kubeConfig:
    secretRef:
      name: wds-kubeconfig
---
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: apps
  namespace: flux-system
spec:
  interval: 5m
  path: ./apps
  sourceRef:
    kind: GitRepository
    name: kubestellar-gitops
  kubeConfig:
    secretRef:
      name: wds-kubeconfig
  dependsOn:
    - name: infrastructure
```

---

## Validation and Monitoring

### Essential kubectl Commands

```bash
# View all BindingPolicies
kubectl get bindingpolicies -A

# Describe a specific policy
kubectl describe bindingpolicy <name>

# View bindings (which workloads are bound to which clusters)
kubectl get bindings -A

# View workloads in WDS
kubectl get deployments,services,configmaps -A

# Check WEC sync status
kubectl get workloadstatus -A
```

### Validation Checklist

1. **BindingPolicy Applied**
   ```bash
   kubectl get bindingpolicy <name> -o jsonpath='{.status.phase}'
   # Expected: Bound
   ```

2. **Clusters Matched**
   ```bash
   kubectl get bindingpolicy <name> -o jsonpath='{.status.clusters}'
   ```

3. **Workloads in WDS**
   ```bash
   kubectl get deployment <name> -n <namespace>
   ```

4. **Workloads on WECs**
   ```bash
   # For each WEC
   kubectl --context <wec-context> get deployment <name> -n <namespace>
   ```

### Monitoring Dashboard

Set up Prometheus metrics for KubeStellar:

```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: kubestellar
spec:
  selector:
    matchLabels:
      app: kubestellar-controller
  endpoints:
    - port: metrics
      interval: 30s
```

Key metrics to monitor:
- `kubestellar_bindings_total` - Total number of bindings
- `kubestellar_sync_duration_seconds` - Sync latency to WECs
- `kubestellar_workload_status` - Workload health across clusters

---

## Advanced Use Cases

### Use Case 1: Canary Deployments

Deploy to a subset of clusters first:

```yaml
# Stage 1: Canary clusters
apiVersion: control.kubestellar.io/v1alpha1
kind: BindingPolicy
metadata:
  name: my-app-canary
spec:
  clusterSelector:
    matchLabels:
      canary: "true"
      env: production
  downsync:
    - apiGroup: "*"
      resources: ["*"]
      namespaces: [my-namespace]
---
# Stage 2: All production (applied after validation)
apiVersion: control.kubestellar.io/v1alpha1
kind: BindingPolicy
metadata:
  name: my-app-production
spec:
  clusterSelector:
    matchLabels:
      env: production
  downsync:
    - apiGroup: "*"
      resources: ["*"]
      namespaces: [my-namespace]
```

### Use Case 2: Regional Configuration

Use Kustomize overlays with region-specific configs:

```
apps/my-app/
├── base/
│   ├── deployment.yaml
│   ├── service.yaml
│   └── kustomization.yaml
├── overlays/
│   ├── us-east/
│   │   ├── kustomization.yaml
│   │   └── config-patch.yaml
│   └── eu-west/
│       ├── kustomization.yaml
│       └── config-patch.yaml
```

### Use Case 3: Disaster Recovery

Automatic failover using priority labels:

```yaml
apiVersion: control.kubestellar.io/v1alpha1
kind: BindingPolicy
metadata:
  name: my-app-dr
spec:
  clusterSelector:
    matchExpressions:
      - key: dr-tier
        operator: In
        values: ["primary", "secondary"]
  downsync:
    - apiGroup: "*"
      resources: ["*"]
      namespaces: [my-namespace]
```

### Use Case 4: Multi-Tenant Isolation

Separate namespaces and policies per tenant:

```yaml
# Tenant A
apiVersion: control.kubestellar.io/v1alpha1
kind: BindingPolicy
metadata:
  name: tenant-a-policy
spec:
  clusterSelector:
    matchLabels:
      tenant: tenant-a
  downsync:
    - apiGroup: "*"
      resources: ["*"]
      namespaces: [tenant-a-ns]
---
# Tenant B
apiVersion: control.kubestellar.io/v1alpha1
kind: BindingPolicy
metadata:
  name: tenant-b-policy
spec:
  clusterSelector:
    matchLabels:
      tenant: tenant-b
  downsync:
    - apiGroup: "*"
      resources: ["*"]
      namespaces: [tenant-b-ns]
```

---

## Troubleshooting

### Issue: BindingPolicy Not Matching Clusters

**Symptoms**: Policy status shows no bound clusters

**Solutions**:
1. Verify cluster labels:
   ```bash
   kubectl get clusters -o wide --show-labels
   ```
2. Check label selector syntax in BindingPolicy
3. Ensure clusters are registered in ITS

### Issue: Workloads Not Syncing to WECs

**Symptoms**: Workloads exist in WDS but not in WECs

**Solutions**:
1. Check KubeStellar controller logs:
   ```bash
   kubectl logs -n kubestellar-system -l app=kubestellar-controller
   ```
2. Verify WEC connectivity:
   ```bash
   kubectl get cluster <wec-name> -o jsonpath='{.status.conditions}'
   ```
3. Check BindingPolicy scope matches workload namespace

### Issue: ArgoCD Shows OutOfSync

**Symptoms**: Application perpetually out of sync

**Solutions**:
1. Check resource differences:
   ```bash
   argocd app diff <app-name>
   ```
2. Ignore KubeStellar status fields:
   ```yaml
   spec:
     ignoreDifferences:
       - group: control.kubestellar.io
         kind: BindingPolicy
         jsonPointers:
           - /status
   ```

### Issue: Flux Reconciliation Failing

**Symptoms**: Kustomization shows error status

**Solutions**:
1. Check Flux logs:
   ```bash
   flux logs --kind=Kustomization --name=<name>
   ```
2. Verify WDS kubeconfig secret:
   ```bash
   kubectl -n flux-system get secret wds-kubeconfig
   ```
3. Test WDS connectivity manually:
   ```bash
   kubectl --kubeconfig=wds.kubeconfig get namespaces
   ```

### Issue: Status Not Aggregating

**Symptoms**: WDS doesn't show WEC status

**Solutions**:
1. Check transport controller:
   ```bash
   kubectl -n kubestellar-system get pods -l component=transport
   ```
2. Verify WEC agent is running:
   ```bash
   kubectl --context <wec> -n kubestellar-agent get pods
   ```

---

## FAQ

### Q: Can I use Helm charts instead of plain YAML?

**A**: Yes. Use ArgoCD's Helm source or Flux's HelmRelease targeting WDS. The rendered manifests will be synced like any other workload.

### Q: What happens if a WEC goes offline?

**A**: KubeStellar tracks cluster health. Workloads remain defined in WDS. When the WEC reconnects, it reconciles to the desired state.

### Q: Can I have different replicas per cluster?

**A**: Use Kustomize overlays or KubeStellar's per-cluster customization features (if available in your version).

### Q: How do I handle secrets?

**A**: Options:
1. Sealed Secrets synced through WDS
2. External Secrets Operator on each WEC
3. Vault integration with WEC-specific auth

### Q: Can I target specific clusters by name?

**A**: While possible with labels, it's not recommended. Use labels for cluster attributes (region, env) to maintain flexibility.

### Q: What's the sync latency?

**A**: Typically seconds to minutes depending on:
- GitOps controller poll interval
- KubeStellar controller reconciliation interval
- Network latency to WECs

---

## Reference

### Repository Structure

```
kubestellar-gitops-integration/
├── apps/                          # Application workloads
│   └── sample-app/
│       ├── deployment.yaml
│       ├── service.yaml
│       └── kustomization.yaml
├── policies/                      # BindingPolicies
│   ├── bindingpolicy.yaml
│   └── cluster-labels.yaml
├── argocd/                        # ArgoCD configurations
│   ├── application.yaml
│   └── project.yaml
├── flux/                          # Flux configurations
│   ├── gitrepository.yaml
│   └── kustomization.yaml
├── scripts/                       # Automation scripts
│   ├── local-test.sh
│   └── quick-demo.sh
├── docs/                          # Documentation
│   ├── architecture.md
│   ├── setup.md
│   ├── troubleshooting.md
│   ├── local-testing.md
│   └── USER_GUIDE.md
└── README.md
```

### API Reference

| Resource | API Group | Description |
|----------|-----------|-------------|
| BindingPolicy | control.kubestellar.io/v1alpha1 | Defines workload-to-cluster binding rules |
| Binding | control.kubestellar.io/v1alpha1 | Runtime binding status (auto-created) |
| Cluster | cluster.kubestellar.io/v1alpha1 | Cluster registration in ITS |
| WorkloadStatus | status.kubestellar.io/v1alpha1 | Aggregated workload status from WECs |

### Useful Links

- [KubeStellar Documentation](https://docs.kubestellar.io/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [Flux Documentation](https://fluxcd.io/docs/)
- [Kustomize Documentation](https://kubectl.docs.kubernetes.io/references/kustomize/)

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | 2026-02-05 | Initial release |

---

*This guide is part of the KubeStellar GitOps Integration project. For issues or contributions, please open an issue on GitHub.*
