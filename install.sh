#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PREFIX="${PREFIX:-/usr/local}"
TARGET="${PREFIX}/bin/lat"

if ((BASH_VERSINFO[0] < 4)); then
    printf 'Bash 4 or newer is required.\n' >&2
    exit 1
fi

for command in ssh awk sed grep find systemctl; do
    if ! command -v "$command" >/dev/null 2>&1; then
        printf 'Missing required command: %s\n' "$command" >&2
        exit 1
    fi
done

chmod +x "${SCRIPT_DIR}/bin/lat" "${SCRIPT_DIR}/install.sh" "${SCRIPT_DIR}/scripts/check.sh"

if [[ -w "${PREFIX}/bin" ]]; then
    ln -sfn "${SCRIPT_DIR}/bin/lat" "$TARGET"
else
    command -v sudo >/dev/null 2>&1 || {
        printf 'Cannot write to %s/bin and sudo is unavailable.\n' "$PREFIX" >&2
        exit 1
    }
    sudo ln -sfn "${SCRIPT_DIR}/bin/lat" "$TARGET"
fi

printf 'Installed lat -> %s\n' "$TARGET"
printf 'Run: lat health --hosts local\n'
