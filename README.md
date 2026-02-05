# KubeStellar + GitOps Integration

This repository demonstrates a pure GitOps workflow where Argo CD and Flux treat KubeStellar WDS as a normal Kubernetes cluster—enabling multi-cluster deployments without custom plugins.

## 📖 Documentation

**Start here:** [User Guide](docs/USER_GUIDE.md) - Complete guide covering everything from concepts to advanced use cases.

| Document | Description |
|----------|-------------|
| [User Guide](docs/USER_GUIDE.md) | Comprehensive user guide with examples |
| [Architecture](docs/architecture.md) | System design and data flow |
| [Setup](docs/setup.md) | Installation and configuration |
| [Local Testing](docs/local-testing.md) | Run the demo on your machine |
| [Troubleshooting](docs/troubleshooting.md) | Common issues and solutions |

## 🚀 Quick Start

```bash
# Clone and run local demo
git clone https://github.com/your-org/kubestellar-gitops-integration.git
cd kubestellar-gitops-integration
chmod +x scripts/*.sh
./scripts/quick-demo.sh
```

## 📁 Repository Layout

```
├── apps/sample-app/     # Demo workload (Deployment, Service)
├── policies/            # BindingPolicy and cluster labels
├── argocd/              # ArgoCD Application and Project
├── flux/                # Flux GitRepository and Kustomization
├── scripts/             # Local test automation
└── docs/                # Full documentation
```

## 🔄 How It Works

```
Git Repo → GitOps Tool → KubeStellar WDS → WECs (via BindingPolicy)
```

1. GitOps controller syncs manifests to WDS
2. BindingPolicy selects target WECs by labels
3. KubeStellar downsyncs workloads to matching WECs
4. Status aggregates back to WDS and GitOps UI

## ✅ Validation Commands

```bash
kubectl get bindings
kubectl describe bindingpolicy gitops-demo-all
kubectl get deployments -A
```

## 📝 Next Steps

1. Read the [User Guide](docs/USER_GUIDE.md)
2. Run the [local demo](docs/local-testing.md)
3. Deploy your own app (see User Guide section 6)
4. Configure ArgoCD or Flux for your environment
