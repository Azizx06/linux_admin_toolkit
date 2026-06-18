#!/usr/bin/env bash

module_services_usage() {
    cat <<'EOF'
Usage:
  lat services [--failed]
  lat services --name SERVICE
  lat services --restart SERVICE [--confirm]
EOF
}

module_services() {
    local mode="failed"
    local service=""
    local host command failed_count

    while (($# > 0)); do
        case "$1" in
            --failed)
                mode="failed"
                shift
                ;;
            --name)
                require_value "$1" "${2-}"
                mode="name"
                service="$2"
                shift 2
                ;;
            --restart)
                require_value "$1" "${2-}"
                mode="restart"
                service="$2"
                shift 2
                ;;
            -h|--help)
                module_services_usage
                return 0
                ;;
            *) die "Unknown services option: $1" ;;
        esac
    done

    [[ -z "$service" || "$service" =~ ^[a-zA-Z0-9_.@-]+$ ]] || die "Invalid service name: ${service}"

    for host in "${SELECTED_HOSTS[@]}"; do
        if ! host_reachable "$host"; then
            add_result "$host" "services" "error" "critical" "Host is unreachable" "$EXEC_OUTPUT"
            continue
        fi

        case "$mode" in
            failed)
                run_host "$host" "systemctl --failed --no-legend --plain 2>/dev/null | sed '/^[[:space:]]*$/d'"
                if ((EXEC_STATUS != 0)); then
                    add_result "$host" "services" "error" "warning" "Unable to inspect services" "$EXEC_OUTPUT"
                elif [[ -n "$EXEC_OUTPUT" ]]; then
                    failed_count="$(printf '%s\n' "$EXEC_OUTPUT" | wc -l | tr -d ' ')"
                    add_result "$host" "services" "warn" "warning" "${failed_count} failed service/unit(s)" "$EXEC_OUTPUT"
                else
                    add_result "$host" "services" "pass" "info" "No failed services"
                fi
                ;;
            name)
                run_host "$host" "systemctl is-active ${service} 2>/dev/null"
                if [[ "$EXEC_OUTPUT" == "active" ]]; then
                    add_result "$host" "service:${service}" "pass" "info" "Service is active"
                else
                    add_result "$host" "service:${service}" "warn" "warning" "Service state: ${EXEC_OUTPUT:-unknown}"
                fi
                ;;
            restart)
                if ((DRY_RUN == 1)); then
                    add_result "$host" "service:${service}" "warn" "warning" "Would restart service; no changes made"
                    continue
                fi
                command_for_root "systemctl restart ${service}"
                command="$REPLY"
                run_host "$host" "$command"
                if ((EXEC_STATUS != 0)); then
                    add_result "$host" "service:${service}" "error" "critical" "Service restart failed" "$EXEC_OUTPUT"
                    continue
                fi
                run_host "$host" "systemctl is-active ${service} 2>/dev/null"
                if [[ "$EXEC_OUTPUT" == "active" ]]; then
                    add_result "$host" "service:${service}" "pass" "info" "Service restarted and is active"
                else
                    add_result "$host" "service:${service}" "error" "critical" "Service did not become active" "$EXEC_OUTPUT"
                fi
                ;;
        esac
    done
}
