#!/usr/bin/env bash

module_patch_usage() {
    cat <<'EOF'
Usage: lat patch [--hosts TARGET] [--confirm] [--verbose]

Without --confirm, apt-get runs in simulation mode. With --confirm, the
toolkit runs apt-get update followed by a non-interactive upgrade. Progress
is always shown; --verbose also streams apt output while commands run.
EOF
}

module_patch() {
    local host update_count command update_output upgrade_output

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
        progress "$host" "Checking connectivity..."
        if ! host_reachable "$host"; then
            progress "$host" "Connection failed."
            add_result "$host" "patch" "error" "critical" "Host is unreachable" "$EXEC_OUTPUT"
            continue
        fi
        progress "$host" "Connected."

        progress "$host" "Checking apt availability..."
        run_host "$host" "command -v apt-get >/dev/null 2>&1"
        if ((EXEC_STATUS != 0)); then
            progress "$host" "apt-get is not available."
            add_result "$host" "patch" "error" "critical" "apt-get is not available"
            continue
        fi

        if ((DRY_RUN == 1)); then
            progress "$host" "Simulating package upgrades..."
            run_host "$host" "LC_ALL=C apt-get -s upgrade 2>/dev/null | sed -n '/^Inst /p'"
            if ((EXEC_STATUS != 0)); then
                progress "$host" "Upgrade simulation failed."
                add_result "$host" "patch-preview" "error" "warning" "Unable to simulate upgrades" "$EXEC_OUTPUT"
                continue
            fi
            if [[ -n "$EXEC_OUTPUT" ]]; then
                update_count="$(printf '%s\n' "$EXEC_OUTPUT" | wc -l | tr -d ' ')"
                progress "$host" "Preview complete: ${update_count} package update(s) available."
                add_result "$host" "patch-preview" "warn" "warning" "${update_count} package update(s) available; no changes made" "$EXEC_OUTPUT"
            else
                progress "$host" "Preview complete: no package updates found."
                add_result "$host" "patch-preview" "pass" "info" "No package updates found; no changes made"
            fi
            continue
        fi

        progress "$host" "Refreshing package lists..."
        command_for_root "export DEBIAN_FRONTEND=noninteractive; apt-get update"
        command="$REPLY"
        if ((VERBOSE == 1)); then
            run_host_stream "$host" "$command"
        else
            run_host "$host" "$command"
        fi
        update_output="$EXEC_OUTPUT"
        if ((EXEC_STATUS != 0)); then
            progress "$host" "Package list refresh failed."
            add_result "$host" "patch-update" "error" "critical" "Package list refresh failed" "$update_output"
            continue
        fi
        progress "$host" "Package lists refreshed."

        progress "$host" "Applying package upgrades..."
        command_for_root "export DEBIAN_FRONTEND=noninteractive; apt-get -y upgrade"
        command="$REPLY"
        if ((VERBOSE == 1)); then
            run_host_stream "$host" "$command"
        else
            run_host "$host" "$command"
        fi
        upgrade_output="$EXEC_OUTPUT"
        if ((EXEC_STATUS != 0)); then
            progress "$host" "Package upgrade failed."
            add_result "$host" "patch-upgrade" "error" "critical" "Package upgrade failed" "$upgrade_output"
            continue
        fi
        progress "$host" "Package upgrades completed."
        add_result "$host" "patch-apply" "pass" "info" "Package updates applied" "$upgrade_output"

        progress "$host" "Checking whether a reboot is required..."
        run_host "$host" "test -f /var/run/reboot-required"
        if ((EXEC_STATUS == 0)); then
            progress "$host" "Reboot is required."
            add_result "$host" "reboot" "warn" "warning" "Reboot is required after patching"
        else
            progress "$host" "No reboot is required."
            add_result "$host" "reboot" "pass" "info" "No reboot required after patching"
        fi
    done
}
