# Build log

Keep this honest and specific. Employers read it to see how you think when something breaks.

## Environment

- Terraform: `terraform version`
- Azure region: `southafricanorth`
- Kubernetes: `kubectl version --short`
- CNI: Flannel

## Checklist (tick only when you can do it without a tutorial; docs allowed)

- [ ] Bootstrap with kubeadm; join workers; install CNI
- [ ] Create a fresh join token (`kubeadm token create --print-join-command`)
- [ ] Provision and destroy the 3-VM lab with Terraform
- [ ] Back up etcd to a file
- [ ] Restore etcd from snapshot and point the cluster at it
- [ ] Upgrade control plane and workers by one minor version
- [ ] Drain, cordon and uncordon a node
- [ ] Create a Role + RoleBinding; verify with `kubectl auth can-i`
- [ ] Write a default-deny NetworkPolicy plus one allow rule
- [ ] Create a PV, PVC and StorageClass; mount into a pod
- [ ] Install and upgrade a Helm release; build a Kustomize overlay
- [ ] Use taints/tolerations, node affinity, resource requests/limits
- [ ] Expose an app with Service and Ingress/Gateway API
- [ ] Debug DNS with CoreDNS and nslookup
- [ ] Fix a NotReady node (kubelet, runtime, certificates)
- [ ] Fix a broken control-plane static pod
- [ ] Fix a Service with no endpoints (selector/label mismatch)
- [ ] Speed: `--dry-run=client -o yaml`, `alias k=kubectl`, vim comfort

## Session notes

### YYYY-MM-DD
- **Did:**
- **Broke:**
- **Fixed:**
- **Learned:**
- **Next:**
