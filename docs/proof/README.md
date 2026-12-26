# Proof artefacts

A repo that says "I built a cluster" is a claim. This folder is the evidence. Capture these as you go
(screenshots or pasted command output), with dates. Delete anything that includes secrets, public IPs
you do not want public, or kubeconfigs.

## Required

- [x] `01-terraform-apply.txt` — trimmed `terraform apply` output showing 3 VMs created.
- [x] `02-nodes-ready.txt` — `kubectl get nodes -o wide` showing 3 `Ready` nodes.
- [x] `03-pods-running.txt` — `kubectl get pods -A` (kube-system healthy).
- [x] `04-etcd-backup.txt` — `etcdctl snapshot save` + `etcdutl snapshot status` output.
- [x] `05-etcd-restore.txt` — restore output and the cluster healthy afterwards.
- [ ] `06-drain-upgrade.txt` — `kubectl drain`, `kubeadm upgrade`, `kubectl uncordon`.
- [x] `07-rbac.txt` — Role/RoleBinding and `kubectl auth can-i` result.
- [ ] `08-networkpolicy.txt` — default-deny + allow rule, with a blocked and an allowed request.
- [x] `09-storage.txt` — PV/PVC bound and mounted into a pod (hostPath, node-pinned; lab caveats noted).
- [x] `10-breakfix.md` — readiness-probe break/fix: symptom, diagnosis, fix, prevention.
- [x] `11-service-no-endpoints.txt` — Service selector/Pod label mismatch: no endpoints, diagnosis, in-place fix, EndpointSlice and traffic verification.

## Optional (strong for interviews)

- [ ] A short screen recording: `kubectl get nodes` and a failing pod being diagnosed and fixed.
- [ ] A one-paragraph "what I would do differently in production" note.
