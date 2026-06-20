#!/usr/bin/env bats

load test_helper

@test "version is available" {
    run bash "$LAT" --version

    [ "$status" -eq 0 ]
    [[ "$output" == "lat 0.1.0" ]]
}

@test "top-level help lists routine modules" {
    run bash "$LAT" --help

    [ "$status" -eq 0 ]
    [[ "$output" == *"health"* ]]
    [[ "$output" == *"patch"* ]]
    [[ "$output" == *"security"* ]]
    [[ "$output" == *"backup"* ]]
}

@test "unknown command fails clearly" {
    run bash "$LAT" impossible

    [ "$status" -eq 1 ]
    [[ "$output" == *"Unknown command: impossible"* ]]
}

@test "service restart is a dry-run by default" {
    run bash "$LAT" services --hosts local --restart ssh

    [ "$status" -eq 2 ]
    [[ "$output" == *"Would restart service; no changes made"* ]]
}

@test "patch reports progress while it runs" {
    run bash "$LAT" patch --hosts local

    [[ "$output" == *"[localhost] Checking connectivity..."* ]]
    [[ "$output" == *"[localhost] Connected."* ]]
    [[ "$output" == *"[localhost] Checking apt availability..."* ]]
}
