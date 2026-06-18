#!/usr/bin/env bats

load test_helper

setup() {
    # shellcheck source=../lib/core.sh
    source "${PROJECT_ROOT}/lib/core.sh"
    # shellcheck source=../lib/output.sh
    source "${PROJECT_ROOT}/lib/output.sh"
    init_results
}

@test "warnings produce exit code 2" {
    add_result "node-a" "disk:/" "warn" "warning" "91% used"

    [ "$(results_exit_code)" -eq 2 ]
}

@test "critical results produce exit code 3" {
    add_result "node-a" "reachability" "error" "critical" "Host is unreachable"

    [ "$(results_exit_code)" -eq 3 ]
}

@test "JSON output escapes result fields" {
    OUTPUT_FORMAT=json
    add_result "node-a" "sample" "pass" "info" 'Quote: "ok"' $'line one\nline two'

    run render_results

    [ "$status" -eq 0 ]
    python3 -c 'import json,sys; json.load(sys.stdin)' <<<"$output"
}
