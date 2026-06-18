#!/usr/bin/env bash

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
LAT="${PROJECT_ROOT}/bin/lat"

make_inventory() {
    local file="$1"
    cat >"$file" <<'EOF'
[local]
node-a connection=local

[web]
node-b host=192.0.2.10 user=ubuntu port=2222
node-c host=192.0.2.11 user=admin

[mixed]
node-a connection=local
node-b host=192.0.2.10 user=ubuntu port=2222
EOF
}
