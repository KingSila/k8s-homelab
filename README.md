# k8s-homelab — self-managed Kubernetes on Azure (Terraform + kubeadm)

A disposable **3-node Kubernetes cluster on Azure** that I provision with Terraform, bootstrap with `kubeadm`, operate (etcd backup/restore, RBAC), then destroy the same day to control cost. The goal is hands-on cluster-admin/operator muscle — not a one-click demo.

> **Status (honest):** Lab rebuilt on 2026-12-24 (`silas-k8s-fxv7`), 3 nodes `Ready` on Kubernetes **v1.37.4** (kubeadm/containerd 2.2.1 on Ubuntu 22.04, Flannel CNI), then destroyed the same day: 17/17 resources destroyed, resource group confirmed gone. Earlier rebuilds: 2026-12-12 (`silas-k8s-ruji`), 2026-12-18 (`silas-k8s-fz8k`).  
> **Proven (evidence below):** cluster build, node join, healthy system pods, etcd snapshot + restore, RBAC, PV/PVC persistence (static hostPath, node-pinned — caveats in proof 09), and a readiness-probe break/fix.  
> **Not claimed yet:** cluster upgrade, NetworkPolicy, StorageClass/dynamic provisioning. Nothing is marked done until its proof file exists.

## What this proves

- **Infrastructure as code:** VNet/NSG/3 VMs/cloud-init provisioned with one `terraform apply` (`terraform/`).
- **Cluster bootstrap:** containerd + kubeadm + kubelet + kubectl installed via cloud-init; `kubeadm init`, Flannel CNI, worker join (`scripts/kubeadm-init.sh`).
- **Operations (real drills):**
  - **etcd backup/restore** — snapshot taken, marker ConfigMap deleted, cluster restored from snapshot, marker returned (`scripts/etcd-backup.sh`, `scripts/etcd-restore.sh`).
  - **RBAC** — Role/RoleBinding created and verified with `kubectl auth can-i` (allowed/denied as expected).
- **Discipline:** rebuildable from code; destroyed after use (`terraform destroy`) so the lab is disposable but the code/evidence is not.

## Evidence (proof artifacts)

| Proof | What it shows |
|---|---|
| [`docs/proof/01-terraform-apply.txt`](docs/proof/01-terraform-apply.txt) | Terraform apply creating the 3-VM lab |
| [`docs/proof/02-nodes-ready.txt`](docs/proof/02-nodes-ready.txt) | `kubectl get nodes -o wide` — 3 `Ready` nodes |
| [`docs/proof/03-pods-running.txt`](docs/proof/03-pods-running.txt) | `kubectl get pods -A` — kube-system healthy |
| [`docs/proof/04-etcd-backup.txt`](docs/proof/04-etcd-backup.txt) | `etcdctl snapshot save` + `etcdutl snapshot status` |
| [`docs/proof/05-etcd-restore.txt`](docs/proof/05-etcd-restore.txt) | Restore from snapshot and cluster healthy after restore |
| [`docs/proof/07-rbac.txt`](docs/proof/07-rbac.txt) | Role/RoleBinding + `kubectl auth can-i` allow/deny |
| [`docs/proof/09-storage.txt`](docs/proof/09-storage.txt) | PV/PVC persistence across pod recreation (hostPath caveats) |
| [`docs/proof/10-breakfix.md`](docs/proof/10-breakfix.md) | Readiness probe diagnosis and in-place Deployment repair |

Full checklist: [`docs/proof/README.md`](docs/proof/README.md). Build notes: [`docs/build-log.md`](docs/build-log.md).

## Architecture

```mermaid
flowchart LR
  dev["Operator laptop"] -- "SSH 22 / API 6443 (my IP only)" --> cp["Control plane VM"]
  cp --- w1["Worker VM 1"]
  cp --- w2["Worker VM 2"]
  subgraph vnet["Azure VNet 10.10.0.0/16 (southafricanorth)"]
    subnet["Subnet 10.10.1.0/24"]
    cp
    w1
    w2
  end
```

- 3x Ubuntu 22.04 VMs (1 control plane, 2 workers) on a private subnet.
- Pod network: `10.244.0.0/16` (Flannel).
- NSG restricts SSH/API to the operator public IP; node-to-node traffic stays on the VNet.
- Details: [`docs/architecture.md`](docs/architecture.md).

## Build / rebuild

Prereqs: Azure CLI (`az login`), Terraform >= 1.6, SSH key, your public IP (`curl ifconfig.me`).

Use Git Bash for the shell steps. `~/.ssh/config` in this environment sets `IdentityFile ~/.ssh/k8s-homelab`
with `IdentitiesOnly yes`, so plain `ssh azureuser@<ip>` and `scp -r scripts azureuser@<ip>:~/` work —
no `-i` needed. `$env:USERPROFILE` is PowerShell-only; in Git Bash it expands to `:USERPROFILE` and fails.
Terraform's `pathexpand("~")` also misresolves on Windows, so `terraform.tfvars` uses an absolute
`ssh_public_key_path` (`C:/Users/smoko/.ssh/k8s-homelab.pub`).

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # set allowed_ssh_cidr = "<your-ip>/32"
terraform init
terraform apply
```

Then (per `next_steps` output):
1. Refresh SSH aliases: `powershell -ExecutionPolicy Bypass -File scripts/update-ssh-config.ps1`
2. `scp -r scripts k8s-cp:~/`
3. On control plane: `ssh k8s-cp`, then `sudo bash scripts/kubeadm-init.sh` (copy the printed join command)
4. On each worker: `ssh k8s-w1` / `ssh k8s-w2`, then `sudo <the join command>`
5. Verify: `kubectl get nodes -o wide` and `kubectl get pods -A`

The update script keeps stable aliases (`k8s-cp`, `k8s-w1`, and `k8s-w2`) even when Azure assigns new public IPs after a rebuild. It updates both Windows and Git Bash SSH configs while preserving the canonical key at `C:\Users\smoko\.ssh\k8s-homelab`.

## Operate (drills)

```bash
# etcd snapshot
sudo bash scripts/etcd-backup.sh

# etcd restore
sudo bash scripts/etcd-restore.sh /var/backups/etcd/<snapshot>.db
```

Planned next drills (not yet proven): NetworkPolicy (requires Calico; Flannel does not enforce NetworkPolicy), StorageClass/dynamic provisioning, and cluster upgrade.

## Cost and cleanup

The lab runs on small Azure VMs and bills hourly — **do not leave it running**.

```bash
cd terraform && terraform destroy
```

## What I would change for production

- Managed control plane (AKS) for production; kubeadm here is for understanding/admin fundamentals.
- Private API endpoint + Azure Bastion (no public SSH).
- Remote Terraform state + CI.
- Observability (metrics/logs/alerts) and backup automation from day one.
- NetworkPolicy-enforcing CNI/policy engine (e.g., Calico) for real policy isolation.

## Repo map

- `terraform/` — infra (network, NSG, VMs, cloud-init)
- `scripts/` — `kubeadm-init.sh`, `etcd-backup.sh`, `etcd-restore.sh`, `join-worker.sh`
- `docs/proof/` — command-output evidence
- `docs/build-log.md` — dated operator log
- `docs/architecture.md` — design/traffic notes
