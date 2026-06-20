#!/usr/bin/env bats

load test_helper

setup() {
    # shellcheck source=../lib/core.sh
    source "${PROJECT_ROOT}/lib/core.sh"
    # shellcheck source=../lib/executor.sh
    source "${PROJECT_ROOT}/lib/executor.sh"

    declare -gA HOST_CONNECTION=([node-a]="local")
    declare -gA HOST_ADDRESS=([node-a]="localhost")
    declare -gA HOST_USER=([node-a]="")
    declare -gA HOST_PORT=([node-a]="22")
    declare -gA HOST_IDENTITY=([node-a]="")
    SSH_TIMEOUT=10
}

@test "streaming executor displays and retains command output" {
    stream_file="${BATS_TEST_TMPDIR}/stream.log"

    run_host_stream node-a "printf 'first\nsecond\n'" 2>"$stream_file"

    [ "$EXEC_STATUS" -eq 0 ]
    [ "$EXEC_OUTPUT" = $'first\nsecond' ]
    grep -q "first" "$stream_file"
    grep -q "second" "$stream_file"
}

@test "streaming executor preserves command failure status" {
    stream_file="${BATS_TEST_TMPDIR}/failure.log"

    if run_host_stream node-a "echo failed-command; exit 7" 2>"$stream_file"; then
        false
    fi

    [ "$EXEC_STATUS" -eq 7 ]
    [ "$EXEC_OUTPUT" = "failed-command" ]
}
