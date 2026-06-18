#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

mapfile -t bash_files < <(find bin lib modules scripts tests -type f \( -name '*.sh' -o -name '*.bash' -o -path 'bin/lat' \))

printf 'Checking Bash syntax...\n'
for file in "${bash_files[@]}"; do
    bash -n "$file"
done

if command -v shellcheck >/dev/null 2>&1; then
    printf 'Running ShellCheck...\n'
    shellcheck bin/lat install.sh lib/*.sh modules/*.sh scripts/*.sh tests/*.bash
else
    printf 'ShellCheck not installed; skipping static analysis.\n'
fi

if command -v bats >/dev/null 2>&1; then
    printf 'Running Bats tests...\n'
    bats tests
else
    printf 'Bats not installed; skipping test suite.\n'
fi
