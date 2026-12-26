#!/usr/bin/env bash
set -Eeuo pipefail

# Refresh stable SSH aliases from the current Terraform outputs.
# Run from Git Bash with:
#   ./scripts/update-ssh-config.sh

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
TERRAFORM_DIR="${1:-$REPO_ROOT/terraform}"

if [[ ! -d "$TERRAFORM_DIR" ]]; then
    printf 'Error: Terraform directory not found: %s\n' "$TERRAFORM_DIR" >&2
    exit 1
fi

if ! command -v terraform >/dev/null 2>&1; then
    printf 'Error: terraform was not found on PATH.\n' >&2
    exit 1
fi

# The canonical key is in the real Windows profile. In this environment Git
# Bash HOME may point at the repository instead of /c/Users/<user>.
if [[ -n "${USERPROFILE:-}" ]] && command -v cygpath >/dev/null 2>&1; then
    WINDOWS_HOME="$(cygpath -u "$USERPROFILE")"
elif [[ -n "${USERPROFILE:-}" ]]; then
    WINDOWS_HOME="${USERPROFILE//\\//}"
    WINDOWS_HOME="/${WINDOWS_HOME/:/}"
else
    WINDOWS_HOME="/c/Users/${USERNAME:-$USER}"
fi

PRIVATE_KEY="$WINDOWS_HOME/.ssh/k8s-homelab"
PUBLIC_KEY="$PRIVATE_KEY.pub"
if [[ ! -f "$PRIVATE_KEY" || ! -f "$PUBLIC_KEY" ]]; then
    printf 'Error: canonical SSH key pair not found:\n  %s\n  %s\n' \
        "$PRIVATE_KEY" "$PUBLIC_KEY" >&2
    exit 1
fi

# Terraform is run from its directory rather than through PowerShell, so this
# works directly in Git Bash and does not depend on PowerShell path syntax.
if ! CONTROL_PLANE_IP="$(cd "$TERRAFORM_DIR" && terraform output -raw control_plane_public_ip 2>/dev/null)"; then
    printf "Error: Terraform output is unavailable. Run 'terraform apply' first.\n" >&2
    exit 1
fi

WORKER_JSON="$(cd "$TERRAFORM_DIR" && terraform output -json worker_public_ips 2>/dev/null)" || {
    printf "Error: Terraform worker outputs are unavailable. Run 'terraform apply' first.\n" >&2
    exit 1
}

# worker_public_ips is a JSON array of IP strings. Extract IPv4 values without
# requiring jq, which is not installed in every Git Bash setup.
mapfile -t WORKER_IPS < <(printf '%s' "$WORKER_JSON" | grep -oE '[0-9]+(\.[0-9]+){3}' || true)

if [[ -z "$CONTROL_PLANE_IP" || "${#WORKER_IPS[@]}" -lt 2 ]]; then
    printf 'Error: Terraform outputs must contain one control-plane IP and at least two worker IPs.\n' >&2
    exit 1
fi

# Git Bash's ssh reads this config. We also refresh the Windows profile config
# so that the same aliases work from PowerShell and Windows OpenSSH.
if [[ -z "${HOME:-}" ]]; then
    printf 'Error: HOME is not set in Git Bash.\n' >&2
    exit 1
fi
GIT_BASH_CONFIG="$HOME/.ssh/config"
WINDOWS_CONFIG="$WINDOWS_HOME/.ssh/config"
if command -v cygpath >/dev/null 2>&1; then
    WINDOWS_IDENTITY="$(cygpath -w "$PRIVATE_KEY")"
else
    WINDOWS_IDENTITY="${USERPROFILE:-C:/Users/${USERNAME:-$USER}}/.ssh/k8s-homelab"
fi
WINDOWS_IDENTITY="${WINDOWS_IDENTITY//\\//}"
GIT_BASH_IDENTITY="$PRIVATE_KEY"

BEGIN='# BEGIN k8s-homelab managed hosts'
END='# END k8s-homelab managed hosts'

update_config() {
    local config="$1"
    local identity_file="$2"
    local config_dir temp_file

    config_dir="$(dirname -- "$config")"
    mkdir -p "$config_dir"
    temp_file="$(mktemp)"

    # Preserve the user's config and replace only our managed block.
    if [[ -f "$config" ]]; then
        awk -v begin="$BEGIN" -v end="$END" '
            $0 == begin { in_managed=1; next }
            in_managed && $0 == end { in_managed=0; next }
            !in_managed { print }
        ' "$config" > "$temp_file"
    fi

    {
        printf '\n%s\n' "$BEGIN"
        printf 'Host k8s-cp\n'
        printf '    HostName %s\n' "$CONTROL_PLANE_IP"
        printf '    User azureuser\n'
        printf '    IdentityFile %s\n' "$identity_file"
        printf '    IdentitiesOnly yes\n\n'

        for index in "${!WORKER_IPS[@]}"; do
            printf 'Host k8s-w%s\n' "$((index + 1))"
            printf '    HostName %s\n' "${WORKER_IPS[$index]}"
            printf '    User azureuser\n'
            printf '    IdentityFile %s\n' "$identity_file"
            printf '    IdentitiesOnly yes\n\n'
        done

        printf '%s\n' "$END"
    } >> "$temp_file"

    chmod 600 "$temp_file"
    mv -- "$temp_file" "$config"
}

update_config "$GIT_BASH_CONFIG" "$GIT_BASH_IDENTITY"

# Avoid writing twice when Git Bash HOME already is the Windows profile.
if [[ "$(cd -- "$(dirname -- "$GIT_BASH_CONFIG")" && pwd -P)" != \
      "$(cd -- "$(dirname -- "$WINDOWS_CONFIG")" && pwd -P)" ]]; then
    update_config "$WINDOWS_CONFIG" "$WINDOWS_IDENTITY"
fi

printf 'SSH aliases updated:\n'
printf '  k8s-cp -> %s\n' "$CONTROL_PLANE_IP"
for index in "${!WORKER_IPS[@]}"; do
    printf '  k8s-w%s -> %s\n' "$((index + 1))" "${WORKER_IPS[$index]}"
done
printf '\nConfigs written to:\n  %s\n  %s\n' "$GIT_BASH_CONFIG" "$WINDOWS_CONFIG"
printf '\nTest with:\n  ssh k8s-cp\n  ssh k8s-w1\n  ssh k8s-w2\n'
