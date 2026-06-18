#!/usr/bin/env bash

module_health_usage() {
    cat <<'EOF'
Usage: lat health [--hosts TARGET] [--disk-warning PERCENT]
EOF
}

module_health() {
    local disk_warning=85
    local host line mount usage failed_count

    while (($# > 0)); do
        case "$1" in
            --disk-warning)
                require_value "$1" "${2-}"
                disk_warning="$2"
                shift 2
                ;;
            -h|--help)
                module_health_usage
                return 0
                ;;
            *) die "Unknown health option: $1" ;;
        esac
    done
    is_positive_integer "$disk_warning" || die "--disk-warning must be a positive integer"

    for host in "${SELECTED_HOSTS[@]}"; do
        if ! host_reachable "$host"; then
            add_result "$host" "reachability" "error" "critical" "Host is unreachable" "$EXEC_OUTPUT"
            continue
        fi
        add_result "$host" "reachability" "pass" "info" "Host is reachable"

        run_host "$host" "uptime -p 2>/dev/null || uptime"
        add_result "$host" "uptime" "pass" "info" "$EXEC_OUTPUT"

        run_host "$host" "awk '{print \$1, \$2, \$3}' /proc/loadavg"
        add_result "$host" "load" "pass" "info" "Load averages: ${EXEC_OUTPUT}"

        run_host "$host" "free -m | awk '/^Mem:/ {printf \"%d%% used (%d/%d MiB)\", (\$3*100)/\$2, \$3, \$2}'"
        add_result "$host" "memory" "pass" "info" "${EXEC_OUTPUT:-Memory data unavailable}"

        run_host "$host" "df -P -x tmpfs -x devtmpfs | awk 'NR > 1 {gsub(\"%\", \"\", \$5); print \$6 \"=\" \$5}'"
        if ((EXEC_STATUS != 0)); then
            add_result "$host" "disk" "error" "warning" "Unable to read disk usage" "$EXEC_OUTPUT"
        else
            while IFS= read -r line; do
                [[ -n "$line" ]] || continue
                mount="${line%%=*}"
                usage="${line##*=}"
                if [[ "$usage" =~ ^[0-9]+$ ]] && ((usage >= disk_warning)); then
                    add_result "$host" "disk:${mount}" "warn" "warning" "${usage}% used"
                else
                    add_result "$host" "disk:${mount}" "pass" "info" "${usage}% used"
                fi
            done <<<"$EXEC_OUTPUT"
        fi

        run_host "$host" "systemctl --failed --no-legend --plain 2>/dev/null | sed '/^[[:space:]]*$/d'"
        if ((EXEC_STATUS != 0)); then
            add_result "$host" "systemd" "error" "warning" "Unable to inspect failed units" "$EXEC_OUTPUT"
        elif [[ -n "$EXEC_OUTPUT" ]]; then
            failed_count="$(printf '%s\n' "$EXEC_OUTPUT" | wc -l | tr -d ' ')"
            add_result "$host" "systemd" "warn" "warning" "${failed_count} failed unit(s)" "$EXEC_OUTPUT"
        else
            add_result "$host" "systemd" "pass" "info" "No failed units"
        fi

        run_host "$host" "test -f /var/run/reboot-required"
        if ((EXEC_STATUS == 0)); then
            add_result "$host" "reboot" "warn" "warning" "Reboot is required"
        else
            add_result "$host" "reboot" "pass" "info" "No reboot required"
        fi
    done
}
