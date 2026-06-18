#!/usr/bin/env bash

module_security_usage() {
    cat <<'EOF'
Usage: lat security [--hosts TARGET]
EOF
}

module_security() {
    local host password_auth root_login

    while (($# > 0)); do
        case "$1" in
            -h|--help)
                module_security_usage
                return 0
                ;;
            *) die "Unknown security option: $1" ;;
        esac
    done

    for host in "${SELECTED_HOSTS[@]}"; do
        if ! host_reachable "$host"; then
            add_result "$host" "security" "error" "critical" "Host is unreachable" "$EXEC_OUTPUT"
            continue
        fi

        run_host "$host" "if command -v sshd >/dev/null 2>&1; then sshd -T 2>/dev/null | awk '/^(passwordauthentication|permitrootlogin) / {print}'; else exit 127; fi"
        if ((EXEC_STATUS == 127)); then
            add_result "$host" "ssh" "warn" "warning" "OpenSSH server is not installed"
        elif ((EXEC_STATUS != 0)); then
            add_result "$host" "ssh" "error" "warning" "Unable to read effective SSH configuration" "$EXEC_OUTPUT"
        else
            password_auth="$(awk '$1 == "passwordauthentication" {print $2}' <<<"$EXEC_OUTPUT")"
            root_login="$(awk '$1 == "permitrootlogin" {print $2}' <<<"$EXEC_OUTPUT")"
            if [[ "$password_auth" == "no" ]]; then
                add_result "$host" "ssh-password" "pass" "info" "Password authentication is disabled"
            else
                add_result "$host" "ssh-password" "warn" "warning" "Password authentication is ${password_auth:-unknown}"
            fi
            case "$root_login" in
                no|prohibit-password|without-password)
                    add_result "$host" "ssh-root" "pass" "info" "Root login policy: ${root_login}"
                    ;;
                *)
                    add_result "$host" "ssh-root" "warn" "warning" "Root login policy: ${root_login:-unknown}"
                    ;;
            esac
        fi

        run_host "$host" "if command -v ufw >/dev/null 2>&1; then ufw status 2>/dev/null | head -n 1; else exit 127; fi"
        if ((EXEC_STATUS == 127)); then
            add_result "$host" "firewall" "warn" "warning" "UFW is not installed"
        elif [[ "$EXEC_OUTPUT" == *"active"* && "$EXEC_OUTPUT" != *"inactive"* ]]; then
            add_result "$host" "firewall" "pass" "info" "$EXEC_OUTPUT"
        else
            add_result "$host" "firewall" "warn" "warning" "${EXEC_OUTPUT:-Unable to determine UFW status}"
        fi

        run_host "$host" "getent group sudo | cut -d: -f4"
        add_result "$host" "sudo-users" "pass" "info" "Sudo group audited" "${EXEC_OUTPUT:-No supplemental sudo users}"

        run_host "$host" "find /etc /usr/local -xdev -type d -perm -0002 -print 2>/dev/null | head -n 20"
        if [[ -n "$EXEC_OUTPUT" ]]; then
            add_result "$host" "writable-paths" "warn" "warning" "World-writable directories found in protected paths" "$EXEC_OUTPUT"
        else
            add_result "$host" "writable-paths" "pass" "info" "No world-writable directories found in checked paths"
        fi
    done
}
