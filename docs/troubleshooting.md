# Troubleshooting

## Argo CD shows OutOfSync
- Confirm WDS is reachable and `destination.server` is correct.
- Verify Argo CD RBAC allows access to WDS namespaces.

## Flux Kustomization not applying
- Check the `wds-kubeconfig` secret exists in flux-system.
- Verify the Git repo URL and credentials.
- Ensure the path `./apps/sample-app` is correct.

## Workloads not downsynced to WECs
- Confirm BindingPolicy exists in WDS:
  - `kubectl get bindingpolicies`
- Ensure cluster labels match the BindingPolicy selector.
- Check WDS and ITS logs for policy evaluation errors.

## No status in WDS
- Verify KubeStellar transport controller is running.
- Check that WEC connectivity is healthy.
