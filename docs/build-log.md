# Build log

Keep this honest and specific. Employers read it to see how you think when something breaks.

## Environment

- Terraform: 1.17.3 (windows_amd64)
- Azure region: `southafricanorth` (Visual Studio Professional subscription)
- Kubernetes: v1.37.4, containerd 2.2.1
- CNI: Flannel
- etcd tooling: etcdctl/etcdutl 3.7.0 (matches the 3.7 server; Ubuntu's 3.3 client cannot read these snapshots)

## Checklist (tick only when you can do it without a tutorial; docs allowed)

- [x] Bootstrap with kubeadm; join workers; install CNI
- [x] Create a fresh join token (`kubeadm token create --print-join-command`)
- [x] Provision and destroy the 3-VM lab with Terraform
- [x] Back up etcd to a file
- [x] Restore etcd from snapshot and point the cluster at it
- [ ] Upgrade control plane and workers by one minor version
- [ ] Drain, cordon and uncordon a node
- [x] Create a Role + RoleBinding; verify with `kubectl auth can-i`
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

### 2026-12-12
- **Did:** Terraform apply (17 resources, 3 VMs), kubeadm init on v1.37.4, joined both workers, Flannel CNI up. All three nodes `Ready`; every system pod `Running`. Captured proofs 01–03. Then the etcd drill: marker ConfigMap → snapshot → delete marker → restore from snapshot → marker returned, cluster healthy. Proofs 04/05. Finished with `terraform destroy`: 17 resources destroyed, resource group confirmed gone, state empty.
- **Broke:** Nothing in the cluster. Two things bit before the build: (1) `az login` looped on `AADSTS50076` because the browser kept reusing an SSO session without an MFA claim; (2) Ubuntu's `etcd-client` is 3.3.25 while k8s 1.37 ships etcd 3.7, so the snapshot scripts would have failed at the first drill.
- **Fixed:** Logged in from a clean CLI profile/InPrivate window so MFA was actually completed. Cloud-init now installs etcdctl/etcdutl 3.7.0; backup uses `etcdctl snapshot save`, status/restore use `etcdutl`.
- **Learned:** Conditional Access can make device-code and normal browser login fail differently. Match your etcd tooling to the server version, and check which subcommands moved between `etcdctl` and `etcdutl` in 3.6+. After a restore, wait for the etcd static pod to actually be `Running` on the restored data dir — the API can answer from the old process for ~10s and make a good restore look broken.
- **Next:** Rebuild, then RBAC (07), NetworkPolicy (08), storage (09), break/fix (10). Upgrade (06) once 1.38 is available. Rebuild with `terraform apply`, bootstrap in ~6 minutes.

### 2026-12-12 (session 2) — solo rebuild + RBAC

- **Did:** Rebuilt the whole lab from a clean state without following command history: `terraform apply`, `scripts/kubeadm-init.sh`, join both workers. 3/3 `Ready` on v1.37.4. Then the RBAC drill: `rbac-drill` namespace, `trainee` ServiceAccount, `pod-reader` Role (get/list/watch pods), RoleBinding, verified `auth can-i` = `yes, no, no`. Proof 07.
- **Broke:** Two failures of my own making. (1) Created the Role in `default` by forgetting `-n`, then got `NotFound` when reading it back from `rbac-drill`. (2) Wrote the RoleBinding subject as `<name>:<namespace>` instead of `<namespace>:<name>` — twice. The API accepted both bindings and granted nothing, which looked identical to "RBAC doesn't work".
- **Fixed:** Deleted and recreated the binding with `--serviceaccount=rbac-drill:trainee`, anchored to the impersonation string `system:serviceaccount:<namespace>:<name>`. Verified `subjects.name` before re-running `auth can-i`.
- **Learned:** A RoleBinding is not validated against existing ServiceAccounts, so a wrong subject fails silently with `Forbidden`. A Role with no binding does nothing. Scope is the whole game: a namespaced Role only authorises its own namespace, and a `ClusterRole` is not cluster-wide access unless you bind it with a `ClusterRoleBinding`.
- **Next:** PV/PVC (09), break/fix (10). NetworkPolicy (08) needs a Calico rebuild — Flannel does not enforce policy.

### 2026-12-19 — rebuild `silas-k8s-vb2l` + imperative kubectl drill (practice, not proof)

- **Did:** Terraform apply after fixing the Windows `pathexpand("~")` SSH-key bug; kubeadm init on v1.37.4, joined w1/w2, 3/3 `Ready`, all system pods Running. Then 30-min imperative drill: pod `nginx`, deployment `new-deployment` (2/2), ClusterIP `my-cs`, ConfigMap `myconfigmap`, Secrets `empty-secret`/`new-secret`, client-side YAML for pod + secret applied from file.
- **Broke / learned:** `kubectl create deployment` requires `--image` (a Deployment is useless without a pod template image). `describe <name>` treats the name as a resource type — use `describe secret <name>`. `get all` does not list ConfigMaps/Secrets, so it cannot prove they are absent. `-ns secret` parses as `-n s`. `secret-sa-sample` was reported "created" but never appeared in `get secrets -A` — manifest namespace mismatch suspected, **not proven**. Service `my-cs` had no endpoints because its `spec.selector` did not match pod labels (and `targetPort` 8000 did not match container port 80).
- **Quiz:** 3 of 4 answered passably; Q4 initially failed, then restated correctly in a follow-up (selector vs labels, port mismatch, verification/fix). Drill counts as explained; no proof file — this was practice on a billable cluster.
- **Next:** Block 2 Sec 9 theory (Services), then drill 10 prep matrix.

### 2026-12-23 - rebuild `silas-k8s-3mim`, CNI pothole, drill 10 paused

- **Did:** Installed Terraform v1.17.3 globally; fixed `.gitignore`; added stable SSH aliases (`k8s-cp` / `k8s-w1` / `k8s-w2`) via `scripts/update-ssh-config.ps1`; rebuilt `silas-k8s-3mim` on v1.37.4 and joined both workers.
- **Broke:** All nodes stayed `NotReady` and CoreDNS stayed `Pending`; kubelet reported `NetworkPluginNotReady` / `cni plugin not initialized`. Flannel had not been applied to the fresh cluster.
- **Fixed:** Applied `kube-flannel.yml`; Flannel pods moved through `Init:1/2` to `Running`, nodes became `Ready`, and CoreDNS was scheduled and Running. Checked why the init-script Flannel step was missed.
- **Learned:** kubeadm does not install a CNI; control-plane static pods and host-networked kube-proxy run without one. CoreDNS was unschedulable because of the `not-ready:NoSchedule` taint. Worker `kubectl` fails with `localhost:8080` because `kubeadm join` does not copy `admin.conf`; run `kubectl` from the control plane.
- **Drill 10:** Fault injected into namespace `drill10`, but paused before diagnosis; no proof file. Cluster destroyed same day: 17/17 resources, `az group exists --name silas-k8s-3mim-rg` = `false`.
- **Next:** Rebuild on a fresh cluster, rerun drill 10, capture `docs/proof/10-breakfix.md`, then destroy same day.

### 2026-12-26 - Service no-endpoints drill completed on `silas-k8s-ryxy`

- **Did:** Deliberately broke the `drill-service/my-nginx` ClusterIP Service by changing its selector from `run=my-nginx` to `run=my-nginx1`. The two nginx Pods remained `1/1 Running` and the Deployment remained `2/2`, but the Service had no endpoints. Compared the Service selector with Pod labels, restored `run=my-nginx` in place, and verified two EndpointSlice addresses plus successful curl through the ClusterIP.
- **Broke:** Service selector/Pod label mismatch; no workload or namespace deletion was used.
- **Learned:** `port` belongs to the Service and `targetPort` belongs to the selected Pod/container. `Running` with a Pod IP does not guarantee Service eligibility: a Pod can be excluded because of failed readiness or because no Service selector matches its labels. A ClusterIP test from the control plane proves in-cluster routing, not external access.
- **Proof:** `docs/proof/11-service-no-endpoints.txt`.
- **Cleanup:** Destroyed the Azure lab the same day: 17/17 resources removed, `az group exists --name silas-k8s-ryxy-rg` returned `false`, and Terraform state was empty.

### 2026-12-24 - drill 10 completed on `silas-k8s-fxv7`

- **Did:** Rebuilt the 3-node v1.37.4 Flannel lab, verified 3/3 nodes Ready and system pods Running, then diagnosed a `drill10/checkout` Deployment with two Running but NotReady nginx pods. The readiness probe requested `/healthz`; nginx returned HTTP 404. Edited the existing Deployment in place to probe `/`, rolled out successfully, and verified both replicas Ready with two Service endpoints.
- **Broke:** The initial hypothesis incorrectly attributed the failure to `Host Port: 0` and a missing host listener. Pod events and an in-container curl showed an HTTP 404, proving nginx was reachable on container port 80.
- **Fixed:** Changed only the readiness probe path from `/healthz` to `/`; no namespace or workload deletion. `kubectl rollout status` succeeded; Deployment became 2/2 available and EndpointSlices listed both pod IPs.
- **Learned:** `Running` means the process is alive; `Ready` means the readiness probe succeeds and the pod is eligible for Service traffic. `Host Port: 0` means no host-port mapping. A Service selector may match pods while their failed readiness probes keep them out of ready endpoints. Validate probe paths against the application and test them in CI/CD.
- **Proof:** `docs/proof/10-breakfix.md`.
- **Cleanup:** `terraform destroy` removed 17/17 resources; `az group exists --name silas-k8s-fxv7-rg` returned `false`; Terraform state listed no resources.
