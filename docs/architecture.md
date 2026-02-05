# KubeStellar + GitOps Architecture

## Components
- **WDS (Workload Definition Space)**: Kubernetes-compatible API server that receives workloads and policies.
- **ITS (Inventory and Transport Space)**: Tracks clusters and metadata (labels used for placement).
- **WECs (Workload Execution Clusters)**: Real Kubernetes clusters where workloads run.
- **BindingPolicy**: Declarative policy that binds WDS workloads to matching WECs based on labels.

## Data Flow
1. GitOps controller (Argo CD or Flux) syncs manifests to **WDS**.
2. WDS stores workloads and BindingPolicies.
3. KubeStellar evaluates BindingPolicies against clusters in ITS.
4. Selected workloads are downsynced and applied to matching WECs.
5. Status aggregates back to WDS, visible to GitOps tools.

## Key Properties
- Git remains the single source of truth.
- GitOps controller treats WDS as a normal Kubernetes cluster.
- BindingPolicies never reference WECs directly.
- Cluster membership changes do not require Git changes.
