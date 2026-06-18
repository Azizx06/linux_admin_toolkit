#!/usr/bin/env bash

module_patch_usage() {
    cat <<'EOF'
Usage: lat patch [--hosts TARGET] [--confirm]

Without --confirm, apt-get runs in simulation mode. With --confirm, the
toolkit runs apt-get update followed by a non-interactive upgrade.
EOF
}

module_patch() {
    local host update_count command

    while (($# > 0)); do
        case "$1" in
            -h|--help)
                module_patch_usage
                return 0
                ;;
            *) die "Unknown patch option: $1" ;;
        esac
    done

    for host in "${SELECTED_HOSTS[@]}"; do
        if ! host_reachable "$host"; then
            add_result "$host" "patch" "error" "critical" "Host is unreachable" "$EXEC_OUTPUT"
            continue
        fi

        run_host "$host" "command -v apt-get >/dev/null 2>&1"
        if ((EXEC_STATUS != 0)); then
            add_result "$host" "patch" "error" "critical" "apt-get is not available"
            continue
        fi

        if ((DRY_RUN == 1)); then
            run_host "$host" "LC_ALL=C apt-get -s upgrade 2>/dev/null | sed -n '/^Inst /p'"
            if ((EXEC_STATUS != 0)); then
                add_result "$host" "patch-preview" "error" "warning" "Unable to simulate upgrades" "$EXEC_OUTPUT"
                continue
            fi
            if [[ -n "$EXEC_OUTPUT" ]]; then
                update_count="$(printf '%s\n' "$EXEC_OUTPUT" | wc -l | tr -d ' ')"
                add_result "$host" "patch-preview" "warn" "warning" "${update_count} package update(s) available; no changes made" "$EXEC_OUTPUT"
            else
                add_result "$host" "patch-preview" "pass" "info" "No package updates found; no changes made"
            fi
            continue
        fi

        command_for_root "export DEBIAN_FRONTEND=noninteractive; apt-get update && apt-get -y upgrade"
        command="$REPLY"
        run_host "$host" "$command"
        if ((EXEC_STATUS == 0)); then
            add_result "$host" "patch-apply" "pass" "info" "Package updates applied" "$EXEC_OUTPUT"
        else
            add_result "$host" "patch-apply" "error" "critical" "Package update failed" "$EXEC_OUTPUT"
        fi

        run_host "$host" "test -f /var/run/reboot-required"
        if ((EXEC_STATUS == 0)); then
            add_result "$host" "reboot" "warn" "warning" "Reboot is required after patching"
        else
            add_result "$host" "reboot" "pass" "info" "No reboot required after patching"
        fi
    done
}
