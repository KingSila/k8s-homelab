# Architecture

## Topology

| Node | Role | Private IP (example) | Notes |
|---|---|---|---|
| `<name>-cp` | control plane | 10.10.1.4 | kubeadm init, etcd, API server |
| `<name>-w1` | worker | 10.10.1.5 | joins with `kubeadm join` |
| `<name>-w2` | worker | 10.10.1.6 | joins with `kubeadm join` |

All three are `Standard_B2s` Ubuntu 22.04 VMs in one subnet. Each has its own static public IP for
SSH only; the NSG restricts SSH (22) and the API (6443) to the operator's current IP.

```mermaid
flowchart LR
  dev["Laptop (Silas)"] -- "SSH 22 / API 6443 from operator IP" --> cp["Control plane 10.10.1.4"]
  cp --- w1["Worker 10.10.1.5"]
  cp --- w2["Worker 10.10.1.6"]
  subgraph vnet["Azure VNet 10.10.0.0/16 / subnet 10.10.1.0/24"]
    cp
    w1
    w2
  end
```

## Network

- **Node subnet:** `10.10.1.0/24`.
- **Pod network:** `10.244.0.0/16` (Flannel default). This must match `--pod-network-cidr`.
- **Service CIDR:** kubeadm default `10.96.0.0/12`.
- Intra-VNet traffic is allowed by the NSG; Flannel encapsulates pod traffic over the node network.

## Bootstrap sequence

1. Terraform creates RG, VNet, subnet, NSG, three public IPs, NICs and VMs.
2. cloud-init installs prerequisites, containerd (with `SystemdCgroup = true`), and
   `kubelet`/`kubeadm`/`kubectl` from `pkgs.k8s.io`.
3. On the control plane, `kubeadm init` writes `/etc/kubernetes/admin.conf`, installs Flannel,
   and prints a join command.
4. Workers run the join command.
5. `kubectl get nodes` shows three `Ready` nodes.

## Design decisions

- **kubeadm, not AKS, for this repo.** A managed cluster hides the control plane. CKA and
  platform interviews probe exactly what kubeadm exposes: certificates, etcd, static pods, upgrades.
- **Terraform for the VMs, scripts for the cluster.** Terraform owns the infrastructure lifecycle;
  the kubeadm steps stay explicit so they can be explained and repeated under exam pressure.
- **Flannel for simplicity.** Calico is a reasonable swap if you want NetworkPolicy at L3/L4 with
  richer policy; Flannel keeps the first build short. NetworkPolicy needs a CNI that supports it.
- **Disposable by design.** The value is `apply → operate → destroy → apply`, not a pet cluster.
