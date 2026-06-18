#!/usr/bin/env bash

module_users_usage() {
    cat <<'EOF'
Usage: lat users [--hosts TARGET] [--audit]
EOF
}

module_users() {
    local host user_count

    while (($# > 0)); do
        case "$1" in
            --audit) shift ;;
            -h|--help)
                module_users_usage
                return 0
                ;;
            *) die "Unknown users option: $1" ;;
        esac
    done

    for host in "${SELECTED_HOSTS[@]}"; do
        if ! host_reachable "$host"; then
            add_result "$host" "users" "error" "critical" "Host is unreachable" "$EXEC_OUTPUT"
            continue
        fi

        run_host "$host" "awk -F: '(\$3 == 0 || \$3 >= 1000) && \$7 !~ /(nologin|false)$/ {print \$1 \":uid=\" \$3 \":shell=\" \$7}' /etc/passwd"
        if ((EXEC_STATUS == 0)); then
            user_count="$(printf '%s\n' "$EXEC_OUTPUT" | sed '/^$/d' | wc -l | tr -d ' ')"
            add_result "$host" "local-users" "pass" "info" "${user_count} interactive local user(s)" "$EXEC_OUTPUT"
        else
            add_result "$host" "local-users" "error" "warning" "Unable to list users" "$EXEC_OUTPUT"
        fi

        run_host "$host" "getent group sudo | cut -d: -f4"
        add_result "$host" "sudo-users" "pass" "info" "Sudo membership audited" "${EXEC_OUTPUT:-No supplemental sudo users}"

        run_host "$host" "awk -F: '(\$2 == \"\" || \$2 == \"!\") {print \$1}' /etc/shadow 2>/dev/null | head -n 20"
        if ((EXEC_STATUS == 0)) && [[ -n "$EXEC_OUTPUT" ]]; then
            add_result "$host" "account-passwords" "warn" "warning" "Accounts with empty or directly locked password fields found" "$EXEC_OUTPUT"
        elif ((EXEC_STATUS != 0)); then
            add_result "$host" "account-passwords" "warn" "warning" "Shadow password audit requires root access"
        else
            add_result "$host" "account-passwords" "pass" "info" "No empty password fields found"
        fi

        run_host "$host" "awk -F: '(\$3 == 0 && \$1 != \"root\") {print \$1}' /etc/passwd"
        if [[ -n "$EXEC_OUTPUT" ]]; then
            add_result "$host" "uid-zero" "fail" "critical" "Non-root UID 0 accounts found" "$EXEC_OUTPUT"
        else
            add_result "$host" "uid-zero" "pass" "info" "No additional UID 0 accounts"
        fi
    done
}
