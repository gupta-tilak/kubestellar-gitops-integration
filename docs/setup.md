# Setup

## Prerequisites
- KubeStellar installed with WDS and ITS available
- Access to WDS kubeconfig
- Argo CD and/or Flux installed

## Register WDS in Argo CD
1. Get the WDS kubeconfig:
   - Save as wds.kubeconfig
2. Add the WDS cluster to Argo CD:
   - `argocd cluster add --kubeconfig wds.kubeconfig <WDS_CONTEXT_NAME>`
3. Update [argocd/application.yaml](../argocd/application.yaml) and [argocd/project.yaml](../argocd/project.yaml):
   - Replace `https://WDS_API_SERVER`
   - Update `repoURL` to your Git repo

## Configure Flux to target WDS
1. Create a kubeconfig secret for WDS in flux-system:
   - `kubectl -n flux-system create secret generic wds-kubeconfig --from-file=value=wds.kubeconfig`
2. Create Git credentials secret if needed:
   - `kubectl -n flux-system create secret generic wds-git-credentials --from-literal=username=<USER> --from-literal=password=<TOKEN>`
3. Update [flux/gitrepository.yaml](../flux/gitrepository.yaml) and [flux/kustomization.yaml](../flux/kustomization.yaml):
   - Set `url` to your Git repo
   - Confirm `path` is `./apps/sample-app`

## Apply GitOps Manifests
### Argo CD
- Apply [argocd/project.yaml](../argocd/project.yaml)
- Apply [argocd/application.yaml](../argocd/application.yaml)

### Flux
- Apply [flux/gitrepository.yaml](../flux/gitrepository.yaml)
- Apply [flux/kustomization.yaml](../flux/kustomization.yaml)

## Cluster Labeling
- Ensure WECs are registered in ITS and labeled:
  - Labels: `region=us-east`, `env=prod`
- Example labels in [policies/cluster-labels.yaml](../policies/cluster-labels.yaml)
