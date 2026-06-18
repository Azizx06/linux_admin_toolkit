#!/usr/bin/env bash

EXEC_OUTPUT=""
EXEC_STATUS=0

run_host() {
    local host="$1"
    local command="$2"
    local connection="${HOST_CONNECTION[$host]}"
    local address="${HOST_ADDRESS[$host]}"
    local user="${HOST_USER[$host]}"
    local port="${HOST_PORT[$host]}"
    local identity="${HOST_IDENTITY[$host]}"
    local target="$address"
    local quoted
    local -a ssh_args=()

    EXEC_OUTPUT=""
    EXEC_STATUS=0

    if [[ "$connection" == "local" ]]; then
        EXEC_OUTPUT="$(bash -lc "$command" 2>&1)"
        EXEC_STATUS=$?
        return "$EXEC_STATUS"
    fi

    [[ -n "$user" ]] && target="${user}@${address}"
    if [[ "$identity" == "~/"* ]]; then
        identity="${HOME}/${identity:2}"
    fi
    ssh_args=(
        -o BatchMode=yes
        -o ConnectTimeout="$SSH_TIMEOUT"
        -o StrictHostKeyChecking=accept-new
        -p "$port"
    )
    [[ -n "$identity" ]] && ssh_args+=(-i "$identity")

    shell_quote "$command"
    quoted="$REPLY"
    EXEC_OUTPUT="$(ssh "${ssh_args[@]}" "$target" "bash -lc ${quoted}" 2>&1)"
    EXEC_STATUS=$?
    return "$EXEC_STATUS"
}

host_reachable() {
    run_host "$1" "true"
}
