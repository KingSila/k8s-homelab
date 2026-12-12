# k8s-homelab — a self-managed Kubernetes cluster on Azure

> **Status:** Deployed and torn down on 2026-12-12 — 3 `Ready` nodes on v1.37.4, rebuilt from scratch a second
> time, etcd backup/restore and RBAC scope proven. Proofs 01–05 and 07 in [`docs/proof/`](docs/proof/). Still
> open: upgrade, NetworkPolicy, storage, break/fix. Nothing is claimed until its proof file exists.

A three-node Kubernetes cluster on Azure, provisioned with Terraform and bootstrapped with kubeadm.
The point is not "I ran `kubeadm init` once". The point is the operational muscle a CKA and a
platform role actually test: cluster bootstrap, CNI, node join, etcd backup/restore, upgrades,
RBAC, network policy, storage, and break/fix.

## What this demonstrates

- **Infrastructure as code** — the whole lab (network, NSG, three VMs, cloud-init) is one `terraform apply`.
- **Cluster bootstrap** — containerd + kubeadm + kubelet on Ubuntu 22.04, CNI install, worker join.
- **Operations** — etcd snapshot + restore, drain/cordon, upgrades, RBAC, NetworkPolicy, PV/PVC.
- **Discipline** — `terraform destroy` and rebuild from scratch. The lab is disposable; the code is not.

## Architecture

See [`docs/architecture.md`](docs/architecture.md).

```mermaid
flowchart LR
  dev["Laptop (Silas)"] -- "SSH 22 / API 6443" --> cp["Control plane"]
  cp --- w1["Worker 1"]
  cp --- w2["Worker 2"]
  subgraph vnet["Azure VNet 10.10.0.0/16"]
    cp
    w1
    w2
  end
```

- Private node network `10.10.1.0/24`, pod network `10.244.0.0/16` (Flannel).
- The NSG allows SSH and the API only from the operator's IP; node-to-node traffic stays on the VNet.

## Build it

Prerequisites: Azure CLI (`az login`), Terraform >= 1.6, an SSH key pair, and a public IP to lock
the NSG to (`curl ifconfig.me`).

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # set allowed_ssh_cidr to YOUR ip/32
terraform init
terraform apply
```

Then follow the printed `next_steps`:

1. `ssh azureuser@<control-plane-ip>` and copy the `scripts/` folder up (`scp -r scripts azureuser@<ip>:~/`).
2. On the control plane: `sudo bash scripts/kubeadm-init.sh` — copy the join command it prints.
3. On each worker: run it as root — `sudo <the join command>` (or copy `scripts/join-worker.sh` up
   and run `sudo bash scripts/join-worker.sh "<join command>"`).
4. Back on the control plane: `kubectl get nodes -w`.

## Operate it (what to show in an interview)

- **etcd backup:** `sudo bash scripts/etcd-backup.sh`
- **etcd restore:** `sudo bash scripts/etcd-restore.sh /var/backups/etcd/<file>.db`
- **Upgrade:** `kubeadm upgrade plan`, follow it on the control plane, then drain → upgrade → uncordon each worker.
- **RBAC:** create a Role/RoleBinding and prove it with `kubectl auth can-i`.
- **NetworkPolicy:** default-deny plus one allow rule.

Record evidence in [`docs/proof/`](docs/proof/README.md) and keep the running log in
[`docs/build-log.md`](docs/build-log.md).

## Cost and cleanup

`Standard_B2s` x3 plus static public IPs costs a few rand per hour — **do not leave it running**.

```bash
cd terraform && terraform destroy
```

## What I would change for production

- Private API endpoint + Azure Bastion instead of public SSH.
- Managed control plane (AKS) for the day job; kubeadm here is for understanding, not production.
- Remote Terraform state and CI, not local state.
- Prometheus/Grafana and alerting from day one.
