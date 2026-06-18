#!/usr/bin/env bash

module_backup_usage() {
    cat <<'EOF'
Usage: lat backup [--path PATH ...] [--max-age-days DAYS]

Default path: /var/backups
EOF
}

module_backup() {
    local max_age_days=2
    local host path quoted_path newest_age
    local -a paths=()

    while (($# > 0)); do
        case "$1" in
            --path)
                require_value "$1" "${2-}"
                paths+=("$2")
                shift 2
                ;;
            --max-age-days)
                require_value "$1" "${2-}"
                max_age_days="$2"
                shift 2
                ;;
            -h|--help)
                module_backup_usage
                return 0
                ;;
            *) die "Unknown backup option: $1" ;;
        esac
    done
    is_positive_integer "$max_age_days" || die "--max-age-days must be a positive integer"
    ((${#paths[@]} > 0)) || paths=("/var/backups")

    for host in "${SELECTED_HOSTS[@]}"; do
        if ! host_reachable "$host"; then
            add_result "$host" "backup" "error" "critical" "Host is unreachable" "$EXEC_OUTPUT"
            continue
        fi

        for path in "${paths[@]}"; do
            shell_quote "$path"
            quoted_path="$REPLY"
            run_host "$host" "test -d ${quoted_path}"
            if ((EXEC_STATUS != 0)); then
                add_result "$host" "backup-path" "warn" "warning" "Backup path does not exist: ${path}"
                continue
            fi

            run_host "$host" "find ${quoted_path} -type f -printf '%T@\n' 2>/dev/null | sort -nr | head -n 1"
            if [[ -z "$EXEC_OUTPUT" ]]; then
                add_result "$host" "backup:${path}" "warn" "warning" "No backup files found"
                continue
            fi
            run_host "$host" "newest=\$(find ${quoted_path} -type f -printf '%T@\n' 2>/dev/null | sort -nr | head -n 1); now=\$(date +%s); printf '%d' \$(( (now - \${newest%.*}) / 86400 ))"
            newest_age="$EXEC_OUTPUT"
            if [[ "$newest_age" =~ ^[0-9]+$ ]] && ((newest_age <= max_age_days)); then
                add_result "$host" "backup:${path}" "pass" "info" "Newest file is ${newest_age} day(s) old"
            else
                add_result "$host" "backup:${path}" "warn" "warning" "Newest file is ${newest_age:-unknown} day(s) old"
            fi
        done

        run_host "$host" "systemctl list-timers --all --no-legend 2>/dev/null | grep -Ei 'backup|snapshot|restic|borg' || true"
        if [[ -n "$EXEC_OUTPUT" ]]; then
            add_result "$host" "backup-timers" "pass" "info" "Backup-related systemd timers found" "$EXEC_OUTPUT"
        else
            add_result "$host" "backup-timers" "warn" "warning" "No backup-related systemd timers found"
        fi
    done
}
