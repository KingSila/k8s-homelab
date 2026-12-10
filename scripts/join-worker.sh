#!/usr/bin/env bash
# Run ON each worker VM with the join command printed by kubeadm init.
# Usage:
#   sudo bash scripts/join-worker.sh "kubeadm join 10.10.1.4:6443 --token ... --discovery-token-ca-cert-hash sha256:..."
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: sudo bash $0 \"<kubeadm join ...>\"" >&2
  exit 1
fi

exec sudo bash -c "$1"
