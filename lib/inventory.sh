#!/usr/bin/env bash

declare -ag INVENTORY_HOSTS=()
declare -ag SELECTED_HOSTS=()
declare -Ag HOST_ADDRESS=()
declare -Ag HOST_USER=()
declare -Ag HOST_PORT=()
declare -Ag HOST_IDENTITY=()
declare -Ag HOST_CONNECTION=()
declare -Ag GROUP_HOSTS=()

inventory_add_group_host() {
    local group="$1"
    local host="$2"
    local existing="${GROUP_HOSTS[$group]-}"
    local members=()

    read -r -a members <<<"$existing"
    if ! contains_word "$host" "${members[@]}"; then
        GROUP_HOSTS["$group"]="${existing:+${existing} }${host}"
    fi
}

load_inventory() {
    local file="$1"
    local line group="" name token key value
    local -a fields=()

    [[ -r "$file" ]] || die "Inventory is not readable: ${file}"

    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%%#*}"
        trim "$line"
        line="$REPLY"
        [[ -z "$line" ]] && continue

        if [[ "$line" =~ ^\[([a-zA-Z0-9_.-]+)\]$ ]]; then
            group="${BASH_REMATCH[1]}"
            GROUP_HOSTS["$group"]="${GROUP_HOSTS[$group]-}"
            continue
        fi

        [[ -n "$group" ]] || die "Inventory host appears before a group: ${line}"
        read -r -a fields <<<"$line"
        name="${fields[0]}"
        [[ "$name" =~ ^[a-zA-Z0-9_.-]+$ ]] || die "Invalid inventory host name: ${name}"

        if ! contains_word "$name" "${INVENTORY_HOSTS[@]}"; then
            INVENTORY_HOSTS+=("$name")
            HOST_ADDRESS["$name"]="$name"
            HOST_USER["$name"]=""
            HOST_PORT["$name"]="22"
            HOST_IDENTITY["$name"]=""
            HOST_CONNECTION["$name"]="ssh"
        fi

        for token in "${fields[@]:1}"; do
            [[ "$token" == *=* ]] || die "Invalid inventory property for ${name}: ${token}"
            key="${token%%=*}"
            value="${token#*=}"
            case "$key" in
                host|ansible_host) HOST_ADDRESS["$name"]="$value" ;;
                user|ansible_user) HOST_USER["$name"]="$value" ;;
                port|ansible_port) HOST_PORT["$name"]="$value" ;;
                identity|identity_file) HOST_IDENTITY["$name"]="$value" ;;
                connection) HOST_CONNECTION["$name"]="$value" ;;
                *) die "Unknown inventory property '${key}' for ${name}" ;;
            esac
        done

        case "${HOST_CONNECTION[$name]}" in
            local|ssh) ;;
            *) die "Unsupported connection for ${name}: ${HOST_CONNECTION[$name]}" ;;
        esac
        if [[ "${HOST_CONNECTION[$name]}" == "ssh" ]]; then
            [[ "${HOST_ADDRESS[$name]}" =~ ^[a-zA-Z0-9_.:-]+$ ]] ||
                die "Invalid SSH address for ${name}: ${HOST_ADDRESS[$name]}"
            [[ -z "${HOST_USER[$name]}" || "${HOST_USER[$name]}" =~ ^[a-zA-Z0-9_.-]+$ ]] ||
                die "Invalid SSH user for ${name}: ${HOST_USER[$name]}"
            is_positive_integer "${HOST_PORT[$name]}" ||
                die "Invalid SSH port for ${name}: ${HOST_PORT[$name]}"
        fi

        inventory_add_group_host "$group" "$name"
    done <"$file"

    ((${#INVENTORY_HOSTS[@]} > 0)) || die "Inventory contains no hosts: ${file}"
}

select_host_once() {
    local host="$1"
    if ! contains_word "$host" "${SELECTED_HOSTS[@]}"; then
        SELECTED_HOSTS+=("$host")
    fi
}

resolve_targets() {
    local selector="$1"
    local target host
    local -a targets=()
    local -a group_members=()

    IFS=',' read -r -a targets <<<"$selector"
    for target in "${targets[@]}"; do
        trim "$target"
        target="$REPLY"
        [[ -n "$target" ]] || continue
        [[ "$target" =~ ^[a-zA-Z0-9_.-]+$ ]] || die "Invalid host selector: ${target}"

        if [[ "$target" == "all" ]]; then
            for host in "${INVENTORY_HOSTS[@]}"; do
                select_host_once "$host"
            done
        elif [[ -v "GROUP_HOSTS[$target]" ]]; then
            read -r -a group_members <<<"${GROUP_HOSTS[$target]}"
            for host in "${group_members[@]}"; do
                select_host_once "$host"
            done
        elif [[ -v "HOST_ADDRESS[$target]" ]]; then
            select_host_once "$target"
        else
            die "Unknown host or group: ${target}"
        fi
    done

    ((${#SELECTED_HOSTS[@]} > 0)) || die "No hosts matched: ${selector}"
}
