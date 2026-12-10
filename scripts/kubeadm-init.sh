#!/usr/bin/env bash
# Run ON the control-plane VM after cloud-init finishes.
# Usage: sudo bash scripts/kubeadm-init.sh [pod-cidr]
set -euo pipefail

POD_CIDR="${1:-10.244.0.0/16}"
NODE_IP="$(hostname -I | awk '{print $1}')"

# Configure kubectl for the human who invoked sudo (not root), so `kubectl get nodes`
# works when they log back in as that user.
TARGET_USER="${SUDO_USER:-$USER}"
TARGET_GROUP="$(id -gn "${TARGET_USER}")"
TARGET_HOME="$(getent passwd "${TARGET_USER}" | cut -d: -f6)"
TARGET_HOME="${TARGET_HOME:-$HOME}"
KUBECONFIG_PATH="${TARGET_HOME}/.kube/config"

echo ">>> kubeadm init (pod CIDR ${POD_CIDR}, API address ${NODE_IP})"
kubeadm init \
  --pod-network-cidr="${POD_CIDR}" \
  --apiserver-advertise-address="${NODE_IP}" \
  --node-name="$(hostname)" 2>&1 | tee /tmp/kubeadm-init.log

echo ">>> configuring kubectl for ${TARGET_USER}"
install -d -o "${TARGET_USER}" -g "${TARGET_GROUP}" -m 0755 "${TARGET_HOME}/.kube"
install -o "${TARGET_USER}" -g "${TARGET_GROUP}" -m 0600 /etc/kubernetes/admin.conf "${KUBECONFIG_PATH}"
export KUBECONFIG="${KUBECONFIG_PATH}"

# Flannel's manifest uses 10.244.0.0/16 by default. Keep POD_CIDR in sync if you change it,
# or switch to Calico and apply its manifest instead.
echo ">>> installing Flannel CNI"
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml

echo ">>> waiting for the control-plane node to become Ready"
kubectl wait --for=condition=Ready node/"$(hostname)" --timeout=180s || true

echo
echo ">>> JOIN COMMAND (run this on each worker):"
kubeadm token create --print-join-command

echo
echo ">>> current nodes:"
kubectl get nodes -o wide
