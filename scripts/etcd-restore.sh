#!/usr/bin/env bash
# Run ON the control-plane VM. DESTRUCTIVE: restores etcd from a snapshot.
# Reference: https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/#restoring-an-etcd-cluster
#
# Usage: sudo bash scripts/etcd-restore.sh /var/backups/etcd/<file>.db
set -euo pipefail

SNAPSHOT="${1:?Usage: sudo bash $0 /path/to/etcd-snapshot.db}"
RESTORE_DIR="${2:-/var/lib/etcd-restore}"

echo ">>> stopping static control-plane pods (moving manifests aside)"
sudo mv /etc/kubernetes/manifests /etc/kubernetes/manifests.bak

echo ">>> restoring snapshot into ${RESTORE_DIR}"
sudo rm -rf "${RESTORE_DIR}"
sudo env ETCDCTL_API=3 etcdctl snapshot restore "${SNAPSHOT}" \
  --data-dir="${RESTORE_DIR}" \
  --initial-cluster="$(hostname)=https://127.0.0.1:2380" \
  --initial-advertise-peer-urls="https://127.0.0.1:2380" \
  --name="$(hostname)"

echo ">>> pointing the etcd static pod at the restored data dir"
if [ -f /etc/kubernetes/manifests.bak/etcd.yaml ]; then
  sudo sed -i "s#/var/lib/etcd#${RESTORE_DIR}#g" /etc/kubernetes/manifests.bak/etcd.yaml
fi

echo ">>> restoring static pod manifests"
sudo mv /etc/kubernetes/manifests.bak /etc/kubernetes/manifests

echo ">>> wait ~60s, then check: kubectl get nodes && kubectl get pods -A"
