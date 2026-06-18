#!/usr/bin/env bash

declare -ag RESULT_HOST=()
declare -ag RESULT_CHECK=()
declare -ag RESULT_STATUS=()
declare -ag RESULT_SEVERITY=()
declare -ag RESULT_MESSAGE=()
declare -ag RESULT_DETAILS=()
RESULT_RUNTIME_ERRORS=0
RESULT_WARNINGS=0
RESULT_CRITICAL=0

init_results() {
    RESULT_HOST=()
    RESULT_CHECK=()
    RESULT_STATUS=()
    RESULT_SEVERITY=()
    RESULT_MESSAGE=()
    RESULT_DETAILS=()
    RESULT_RUNTIME_ERRORS=0
    RESULT_WARNINGS=0
    RESULT_CRITICAL=0
}

add_result() {
    local host="$1"
    local check="$2"
    local status="$3"
    local severity="$4"
    local message="$5"
    local details="${6-}"

    RESULT_HOST+=("$host")
    RESULT_CHECK+=("$check")
    RESULT_STATUS+=("$status")
    RESULT_SEVERITY+=("$severity")
    RESULT_MESSAGE+=("$message")
    flatten_text "$details"
    RESULT_DETAILS+=("$REPLY")

    [[ "$status" == "error" ]] && ((RESULT_RUNTIME_ERRORS += 1))
    [[ "$severity" == "warning" ]] && ((RESULT_WARNINGS += 1))
    [[ "$severity" == "critical" ]] && ((RESULT_CRITICAL += 1))
}

json_escape() {
    local value="${1-}"
    value="${value//\\/\\\\}"
    value="${value//\"/\\\"}"
    value="${value//$'\n'/\\n}"
    value="${value//$'\r'/\\r}"
    value="${value//$'\t'/\\t}"
    REPLY="$value"
}

render_console() {
    local i
    printf '%-18s %-18s %-8s %-9s %s\n' "HOST" "CHECK" "STATUS" "SEVERITY" "MESSAGE"
    printf '%-18s %-18s %-8s %-9s %s\n' "------------------" "------------------" "--------" "---------" "-------"
    for ((i = 0; i < ${#RESULT_HOST[@]}; i++)); do
        printf '%-18s %-18s %-8s %-9s %s\n' \
            "${RESULT_HOST[$i]}" "${RESULT_CHECK[$i]}" "${RESULT_STATUS[$i]}" \
            "${RESULT_SEVERITY[$i]}" "${RESULT_MESSAGE[$i]}"
        if [[ -n "${RESULT_DETAILS[$i]}" ]]; then
            printf '  details: %s\n' "${RESULT_DETAILS[$i]}"
        fi
    done
    printf '\nSummary: %d result(s), %d warning(s), %d critical, %d runtime error(s)\n' \
        "${#RESULT_HOST[@]}" "$RESULT_WARNINGS" "$RESULT_CRITICAL" "$RESULT_RUNTIME_ERRORS"
}

render_json() {
    local i comma="" generated
    generated="$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
    printf '{"generated_at":"%s","results":[' "$generated"
    for ((i = 0; i < ${#RESULT_HOST[@]}; i++)); do
        printf '%s' "$comma"
        json_escape "${RESULT_HOST[$i]}"; local host="$REPLY"
        json_escape "${RESULT_CHECK[$i]}"; local check="$REPLY"
        json_escape "${RESULT_STATUS[$i]}"; local status="$REPLY"
        json_escape "${RESULT_SEVERITY[$i]}"; local severity="$REPLY"
        json_escape "${RESULT_MESSAGE[$i]}"; local message="$REPLY"
        json_escape "${RESULT_DETAILS[$i]}"; local details="$REPLY"
        printf '{"host":"%s","check":"%s","status":"%s","severity":"%s","message":"%s","details":"%s"}' \
            "$host" "$check" "$status" "$severity" "$message" "$details"
        comma=","
    done
    printf '],"summary":{"total":%d,"warnings":%d,"critical":%d,"runtime_errors":%d}}\n' \
        "${#RESULT_HOST[@]}" "$RESULT_WARNINGS" "$RESULT_CRITICAL" "$RESULT_RUNTIME_ERRORS"
}

render_results() {
    if [[ "$OUTPUT_FORMAT" == "json" ]]; then
        render_json
    else
        render_console
    fi
}

results_exit_code() {
    if ((RESULT_CRITICAL > 0)); then
        printf '3'
    elif ((RESULT_RUNTIME_ERRORS > 0)); then
        printf '1'
    elif ((RESULT_WARNINGS > 0)); then
        printf '2'
    else
        printf '0'
    fi
}
