#!/usr/bin/env bash

EXEC_OUTPUT=""
EXEC_STATUS=0
declare -ag SSH_COMMAND=()

prepare_ssh_command() {
    local host="$1"
    local command="$2"
    local address="${HOST_ADDRESS[$host]}"
    local user="${HOST_USER[$host]}"
    local port="${HOST_PORT[$host]}"
    local identity="${HOST_IDENTITY[$host]}"
    local target="$address"
    local quoted

    [[ -n "$user" ]] && target="${user}@${address}"
    if [[ "$identity" == "~/"* ]]; then
        identity="${HOME}/${identity:2}"
    fi

    SSH_COMMAND=(
        ssh
        -o BatchMode=yes
        -o ConnectTimeout="$SSH_TIMEOUT"
        -o StrictHostKeyChecking=accept-new
        -p "$port"
    )
    [[ -n "$identity" ]] && SSH_COMMAND+=(-i "$identity")

    shell_quote "$command"
    quoted="$REPLY"
    SSH_COMMAND+=("$target" "bash -lc ${quoted}")
}

run_host() {
    local host="$1"
    local command="$2"
    local connection="${HOST_CONNECTION[$host]}"

    EXEC_OUTPUT=""
    EXEC_STATUS=0

    if [[ "$connection" == "local" ]]; then
        EXEC_OUTPUT="$(bash -lc "$command" 2>&1)"
        EXEC_STATUS=$?
        return "$EXEC_STATUS"
    fi

    prepare_ssh_command "$host" "$command"
    EXEC_OUTPUT="$("${SSH_COMMAND[@]}" 2>&1)"
    EXEC_STATUS=$?
    return "$EXEC_STATUS"
}

run_host_stream() {
    local host="$1"
    local command="$2"
    local connection="${HOST_CONNECTION[$host]}"
    local output_file

    output_file="$(mktemp "${TMPDIR:-/tmp}/lat-output.XXXXXX")" ||
        die "Unable to create temporary output file"
    EXEC_OUTPUT=""
    EXEC_STATUS=0

    if [[ "$connection" == "local" ]]; then
        bash -lc "$command" 2>&1 | tee "$output_file" >&2
        EXEC_STATUS=${PIPESTATUS[0]}
    else
        prepare_ssh_command "$host" "$command"
        "${SSH_COMMAND[@]}" 2>&1 | tee "$output_file" >&2
        EXEC_STATUS=${PIPESTATUS[0]}
    fi

    EXEC_OUTPUT="$(<"$output_file")"
    rm -f -- "$output_file"
    return "$EXEC_STATUS"
}

host_reachable() {
    run_host "$1" "true"
}
