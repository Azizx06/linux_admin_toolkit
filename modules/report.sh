#!/usr/bin/env bash

module_report_usage() {
    cat <<'EOF'
Usage: lat report [--hosts TARGET] [--disk-warning PERCENT]
                  [--backup-path PATH] [--max-age-days DAYS]
EOF
}

module_report() {
    local disk_warning=85
    local backup_path="/var/backups"
    local max_age_days=2

    while (($# > 0)); do
        case "$1" in
            --disk-warning)
                require_value "$1" "${2-}"
                disk_warning="$2"
                shift 2
                ;;
            --backup-path)
                require_value "$1" "${2-}"
                backup_path="$2"
                shift 2
                ;;
            --max-age-days)
                require_value "$1" "${2-}"
                max_age_days="$2"
                shift 2
                ;;
            -h|--help)
                module_report_usage
                return 0
                ;;
            *) die "Unknown report option: $1" ;;
        esac
    done

    # shellcheck source=health.sh
    source "${LAT_ROOT}/modules/health.sh"
    # shellcheck source=services.sh
    source "${LAT_ROOT}/modules/services.sh"
    # shellcheck source=security.sh
    source "${LAT_ROOT}/modules/security.sh"
    # shellcheck source=users.sh
    source "${LAT_ROOT}/modules/users.sh"
    # shellcheck source=backup.sh
    source "${LAT_ROOT}/modules/backup.sh"
    # shellcheck source=patch.sh
    source "${LAT_ROOT}/modules/patch.sh"

    module_health --disk-warning "$disk_warning"
    module_services --failed
    module_security
    module_users --audit
    module_backup --path "$backup_path" --max-age-days "$max_age_days"

    local previous_dry_run="$DRY_RUN"
    DRY_RUN=1
    module_patch
    DRY_RUN="$previous_dry_run"
}
