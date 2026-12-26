# Project instructions — k8s-homelab

Read this before acting. It is the standing context for every session in this repo.

## Who and why

Silas Mokone — Technical Systems Analyst at Investec (Azure Pipelines, Terraform, production support), 15+ years IT.
Target: DevOps / Platform Engineer / SRE / Cloud Engineer. CKA is a credibility asset, **not** a funded deadline:
job applications come first, the exam is booked when cash or an employer covers it.

This repo is the proof artifact: a disposable 3-node Azure Kubernetes lab built with Terraform + kubeadm,
destructively tested then destroyed. Study plan and week-by-week progress live in
`C:\agentfolders\DevOps\DevOpsCareer_Tracker.md` (source of truth — do not duplicate it here).

## Coaching contract (in force)

- **Silas types every drill command.** Do not run drill steps for him. He drives; the agent briefs, times, unblocks, quizzes, reviews.
- Give **objective, constraints, success criteria, timebox** — not a list of commands.
- Lifelines: *"hint"* = a nudge. *"stuck"* = after ~10 minutes, point at the path but still don't type it.
- **Exam mode** for drills: only `kubernetes.io/docs`, `kubernetes.io/blog`, `helm.sh/docs`,
  `gateway-api.sigs.k8s.io`, task quick-reference links, `kubectl explain`, man pages.
  No Google, GitHub, blogs, or AI. He may use anything in real work; drills stay clean.
- Agent may touch the repo to commit his proof artifacts, fix genuine code bugs, and update docs.
- Quiz after each drill: if he cannot explain why it worked, it does not count.

## Honesty rule

Nothing is claimed until its proof file exists in `docs/proof/`. Never tick a checklist item or soften
the README status without an artifact from a real run. Every proof names the cluster it came from
(`silas-k8s-<suffix>-*` changes each rebuild).

## Current state (update this block at the end of each session)

- **Proven:** 01–03 (terraform apply, nodes Ready, pods Running), 04–05 (etcd backup + restore with marker ConfigMap surviving), 07 (RBAC Role/RoleBinding, `auth can-i` = yes/no/no), 09 (PV/PVC Bound, data persisted across pod delete/recreate on `silas-k8s-fz8k`, hostPath node-pinned; caveats in proof), 10 (readiness-probe break/fix on `silas-k8s-fxv7`, proof in `docs/proof/10-breakfix.md`), 11 (Service selector/Pod label mismatch on `silas-k8s-ryxy`, fixed in place and verified through EndpointSlice and ClusterIP curl, proof in `docs/proof/11-service-no-endpoints.txt`).
- **Done hands-on, no proof file yet:** full rebuild driven by Silas on 2026-12-12 (`silas-k8s-ruji-*`), all 3 nodes Ready v1.37.4. Cluster destroyed the same day (17/17 resources, RG confirmed gone, state empty).
- **Latest drill (2026-12-18):** 09 storage completed on `silas-k8s-fz8k` (v1.37.4, Flannel). Proof committed (`37db354`). Cluster destroyed same day: `terraform destroy` 17/17 destroyed, `az group exists --name silas-k8s-fz8k-rg` = `false`.
- **Latest session (2026-12-19):** rebuilt `silas-k8s-vb2l` (v1.37.4) after fixing the Windows `pathexpand("~")` SSH-key bug; 3 nodes Ready, all system pods Running. Ran a 30-min imperative kubectl drill (practice, **no proof file**): pod/deployment/ClusterIP service/ConfigMap/Secrets/dry-run YAML. Quiz failed Q4 (Service endpoints + selector/label mismatch), so the drill does **not** count. Destroyed same day: 17/17 resources, `az group exists --name silas-k8s-vb2l-rg` = `false`, state empty. Tooling fixed: absolute SSH key path, Git Bash SSH config, oh-my-posh + Caskaydia Nerd font, documented in `docs/tooling.md`.
- **Latest session (2026-12-23):** installed Terraform v1.17.3 globally; fixed `.gitignore` (removed accidental 260-file npm tree); added `scripts/update-ssh-config.ps1` for stable SSH aliases `k8s-cp` / `k8s-w1` / `k8s-w2`; rebuilt `silas-k8s-3mim` (v1.37.4). Hit the kubeadm CNI pothole: nodes NotReady and CoreDNS Pending because Flannel had not been applied; applied Flannel, then 3/3 Ready and all system pods Running. Worker `kubectl` `localhost:8080` explained: `kubeadm join` does not copy `admin.conf`. Drill 10 fault was injected into namespace `drill10` but paused before diagnosis; no proof file. Destroyed same day: 17/17 resources, `az group exists --name silas-k8s-3mim-rg` = `false`.
- **Latest drill (2026-12-24):** completed drill 10 on `silas-k8s-fxv7` (v1.37.4, Flannel). Diagnosed nginx readiness probe `/healthz` returning 404 while pods were Running; edited the Deployment probe to `/`, verified 2/2 Ready and Service endpoints populated. Proof captured in `docs/proof/10-breakfix.md`. Cluster destroyed same day: 17/17 resources, RG confirmed gone, state empty.
- **Next:** review proof 10 and continue with the planned Kubernetes study sequence. Upgrade 06 remains blocked pending confirmation that Kubernetes 1.38 is GA and available via kubeadm; NetworkPolicy 08 requires a Calico rebuild.
- **Next session also:** review the fresh JobAgent report with Silas (`C:\agentfolders\DevOps\reports\jobagent_2026-12-12.json` + PDF). Result was thin: **no apply-now roles**, 3 bench — vCluster Labs 68 (EMEA, EUR 60–125k, 8 days old, Go gap), Collectly 66 (GMT-7…+4, $85–108k, GCP/Ansible gap), Netsurit 62 (SA, R110–120k/month, stale posting). **Filter hard: permanent/EOR or SA permanent only** (gate 0 in `JobAgent.md`); vCluster and Collectly are direct contracts, so they are not resignable offers as they stand.
- **Financial constraint (hard):** sole income, two children in school, bond, car, no runway, medical aid via employer. No resignation except into permanent employment. Freelance gigs = buffer-building side income only.
- **Pipeline as of 2026-12-20 (Gmail reconciled):** 3 live — SecuritEase (silent since 12-09; follow-up drafted, not sent), SANS (CV sent 12-17, awaiting reply), Alignerr (AI gig, silent). **Jibble rejected 12-19** (different candidate), BVNK rejected 12-08, RELX rejected 12-10, Begun gig declined 12-14, TELUS gig declined 12-10. New micro1 side-gig lead 12-14 (not applied). No interviews or offers. Tracker: `C:\agentfolders\DevOps\applications\Applications_Tracker.md`.
- **JobAgent (2026-12-19):** single agent; `JobAgent.md` contains the runbook and v3 decision rules. Skills: `cv-tailor`, `job-scan`, `proof-capture`. The three 2026-12-18 bench roles each have at least two hard gaps and are excluded under v3.
- **Blocked / re-check:** 06 upgrade was pending 1.38 GA (~Dec 16, 2026 — date now passed). Confirm 1.38 is actually GA and available via `kubeadm` before scheduling the drill. Lab is on 1.37.4 = current CKA version.
- **Flannel caveat:** Flannel does **not** enforce NetworkPolicy. Proof 08 must come from a Calico (or Calico-policy-only) rebuild, otherwise the result is fake.
- Repo commits: `1e3adfe` deploy, `a52ed8c` proofs 04–05, `d4e6528` destroy, `37db354` proof 09 storage.

## Cost and safety rules

- Azure bills by the hour. No cluster left up overnight; `terraform destroy` the same day, verify with
  `az group exists --name silas-k8s-heug-rg`.
- Before every `terraform apply`: `curl ifconfig.me` and match `allowed_ssh_cidr` in `terraform/terraform.tfvars`.
- SSH (Git Bash): `~` here is `/c/agentfolders/DevOps/repos`, **not** `/c/Users/smoko` — so `ssh -i ~/.ssh/k8s-homelab` fails. Use `ssh -i /c/Users/smoko/.ssh/k8s-homelab azureuser@<ip>` or plain `ssh azureuser@<ip>` (config now in both `%USERPROFILE%\.ssh\config` and `repos\.ssh\config`). `$env:USERPROFILE` is PowerShell-only. Full rules, Windows Terminal tabs, and docx/pdf→markdown: `docs/tooling.md`.
- Use `az` via `export PATH="$PATH:/c/Program Files/Microsoft SDKs/Azure/CLI2/wbin"` in this shell.
- `terraform.tfstate`, `.terraform/`, `terraform.tfvars` are gitignored — infra state stays local.

## Known gotchas (learned the hard way)

- Terraform's `pathexpand("~/.ssh/...")` does **not** resolve to the user home on Windows in this repo — it expanded to `C:\agentfolders\DevOps\repos\.ssh\...` and `file()` failed. Keep an **absolute** `ssh_public_key_path` in `terraform/terraform.tfvars` (`C:/Users/smoko/.ssh/k8s-homelab.pub`).
- Ubuntu 22.04 ships `etcd-client` 3.3, which cannot read a 3.7 snapshot. cloud-init installs etcdctl **and** etcdutl 3.7.0;
  `snapshot status`/`restore` moved to `etcdutl` in etcd 3.6+.
- After an etcd restore the API can answer from the old process for ~10s. Wait for the etcd static pod to be
  `Running` on the restored `--data-dir` before declaring failure (see `docs/proof/05-etcd-restore.txt`).
- `sudo kubectl` reads `/root/.kube/config` and fails with `localhost:8080 connection refused`. kubeadm writes the
  user kubeconfig to `~/.kube/config`; use `sudo` for `kubeadm`/`crictl`, not `kubectl`.
- Node `Ready` is a kubelet condition, not proof CNI works. Check `kubectl get pods -A | grep -v 'Running\|Completed'`.
- `kubeadm join` does not copy `admin.conf` to workers. Plain `kubectl` on a worker fails with `localhost:8080 connection refused` because it has no `~/.kube/config`; run `kubectl` from the control plane (or copy a kubeconfig only for lab use).

## Map of the repo

- `terraform/` — network, 3 VMs, NSG, cloud-init. `cloud-init/common.yaml.tftpl` installs k8s 1.37 + etcd 3.7 tooling.
- `scripts/kubeadm-init.sh` — init, kubeconfig copy, Flannel, join command.
- `scripts/update-ssh-config.ps1` — refreshes `k8s-cp` / `k8s-w1` / `k8s-w2` aliases from Terraform outputs.
- `scripts/etcd-backup.sh` / `etcd-restore.sh` — snapshot + restore drill.
- `docs/proof/` — numbered evidence files, checklist in `docs/proof/README.md`.
- `docs/build-log.md` — dated operator journal: did / learned / next.
- `docs/tooling.md` — SSH key rules for Git Bash, Windows Terminal tabs, and docx/pdf → markdown workflow.
- `README.md` — status banner must stay honest.
