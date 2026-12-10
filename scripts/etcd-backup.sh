#!/usr/bin/env bash
# Run ON the control-plane VM. Requires etcdctl (installed by cloud-init: etcd-client).
# Usage: sudo bash scripts/etcd-backup.sh [output-dir]
set -euo pipefail

OUT_DIR="${1:-/var/backups/etcd}"
mkdir -p "${OUT_DIR}"
FILE="${OUT_DIR}/etcd-$(date +%Y%m%d-%H%M%S).db"

sudo env ETCDCTL_API=3 etcdctl \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key \
  snapshot save "${FILE}"

sudo env ETCDCTL_API=3 etcdctl --write-out=table snapshot status "${FILE}"
echo "snapshot saved: ${FILE}"
