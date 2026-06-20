#!/usr/bin/env bash

LAT_VERSION="0.1.0"

die() {
    printf 'lat: %s\n' "$*" >&2
    exit 1
}

progress() {
    local host="$1"
    shift
    printf '[%s] %s\n' "$host" "$*" >&2
}

require_value() {
    [[ -n "${2-}" ]] || die "$1 requires a value"
}

is_positive_integer() {
    [[ "$1" =~ ^[1-9][0-9]*$ ]]
}

trim() {
    local value="$1"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    REPLY="$value"
}

flatten_text() {
    local value="${1-}"
    value="${value//$'\r'/}"
    value="${value//$'\n'/; }"
    value="${value//$'\t'/ }"
    while [[ "$value" == *"  "* ]]; do
        value="${value//  / }"
    done
    REPLY="${value:0:1200}"
}

shell_quote() {
    printf -v REPLY '%q' "$1"
}

command_for_root() {
    local command="$1"
    shell_quote "$command"
    local quoted="$REPLY"
    REPLY="if [ \"\$(id -u)\" -eq 0 ]; then bash -lc ${quoted}; elif command -v sudo >/dev/null 2>&1; then sudo -n bash -lc ${quoted}; else echo 'root privileges required' >&2; exit 1; fi"
}

contains_word() {
    local needle="$1"
    shift
    local item
    for item in "$@"; do
        [[ "$item" == "$needle" ]] && return 0
    done
    return 1
}
