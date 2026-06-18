#!/usr/bin/env bats

load test_helper

setup() {
    INVENTORY_FILE="${BATS_TEST_TMPDIR}/hosts.ini"
    make_inventory "$INVENTORY_FILE"

    # shellcheck source=../lib/core.sh
    source "${PROJECT_ROOT}/lib/core.sh"
    # shellcheck source=../lib/inventory.sh
    source "${PROJECT_ROOT}/lib/inventory.sh"
}

@test "group selection resolves each member" {
    load_inventory "$INVENTORY_FILE"
    resolve_targets "web"

    [ "${#SELECTED_HOSTS[@]}" -eq 2 ]
    [ "${SELECTED_HOSTS[0]}" = "node-b" ]
    [ "${SELECTED_HOSTS[1]}" = "node-c" ]
}

@test "comma-separated selection is deduplicated" {
    load_inventory "$INVENTORY_FILE"
    resolve_targets "local,mixed,node-a"

    [ "${#SELECTED_HOSTS[@]}" -eq 2 ]
    [ "${SELECTED_HOSTS[0]}" = "node-a" ]
    [ "${SELECTED_HOSTS[1]}" = "node-b" ]
}

@test "host properties are parsed" {
    load_inventory "$INVENTORY_FILE"

    [ "${HOST_ADDRESS[node-b]}" = "192.0.2.10" ]
    [ "${HOST_USER[node-b]}" = "ubuntu" ]
    [ "${HOST_PORT[node-b]}" = "2222" ]
    [ "${HOST_CONNECTION[node-a]}" = "local" ]
}
