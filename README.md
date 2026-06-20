# Linux Admin Toolkit

`lat` is a Bash CLI for routine Ubuntu and Debian administration. It can run
checks locally or against host groups over SSH, print readable terminal
results, and emit JSON for scripts and future integrations.

## Current Features

- Health checks: reachability, uptime, load, memory, disks, failed units, and
  reboot-required state.
- Patch management: safe apt simulation by default and confirmed upgrades.
- Service operations: failed-unit inspection, service status, and confirmed
  restarts.
- Security audit: SSH policy, UFW, sudo membership, and writable directories.
- User audit: interactive accounts, sudo membership, shadow state, and UID 0.
- Backup verification: path existence, newest-file age, and systemd timers.
- Combined reports with stable exit codes and console or JSON output.

## Linux VM Setup

Copy or clone the entire project onto an Ubuntu/Debian VM. Windows may not
preserve executable bits, so invoke the installer through Bash:

```bash
cd linux_admin_toolkit
bash install.sh
```

The installer fixes executable bits and creates `/usr/local/bin/lat` as a
symlink to this checkout.
Alternatively, run the CLI directly with `bash bin/lat`.

Optional development tools:

```bash
sudo apt-get update
sudo apt-get install -y shellcheck bats
./scripts/check.sh
```

## Quick Start

The included inventory contains the local VM:

```bash
lat health --hosts local
lat services --hosts local --failed
lat security --hosts local
lat users --hosts local --audit
lat backup --hosts local --path /var/backups
lat patch --hosts local
lat report --hosts local
lat report --hosts local --json
```

`lat patch` only simulates upgrades unless `--confirm` is supplied:

```bash
lat patch --hosts local --confirm
```

Patch commands print concise progress messages while they run. Add `--verbose`
to stream live apt output; progress and verbose output use stderr, so JSON on
stdout remains valid:

```bash
lat patch --hosts local --confirm --verbose
lat patch --hosts local --json > patch-result.json
```

Service restarts use the same protection:

```bash
lat services --hosts local --restart ssh
lat services --hosts local --restart ssh --confirm
```

Confirmed actions require root or passwordless `sudo` on the target. This makes
remote automation predictable and prevents a hidden password prompt.

## Inventory

Edit `inventory/hosts.ini`:

```ini
[local]
localhost connection=local

[web]
web-01 host=10.0.0.11 user=ubuntu port=22
web-02 host=10.0.0.12 user=ubuntu identity=~/.ssh/id_ed25519

[db]
db-01 host=10.0.0.21 user=admin
```

Targets can be groups, individual host names, comma-separated values, or
`all`:

```bash
lat health --hosts web
lat health --hosts web-01
lat health --hosts web,db-01
lat health --hosts all
```

Use another inventory with `--inventory /path/to/hosts.ini`.

SSH connections use batch mode, a 10-second connection timeout, and
`StrictHostKeyChecking=accept-new`. Change the timeout with `--timeout`.

## Output and Exit Codes

Console output is the default. Use `--json` or `--format json` for structured
results.

| Code | Meaning |
| ---: | --- |
| `0` | Checks completed without warnings |
| `1` | A command or runtime operation failed |
| `2` | Checks completed with warnings |
| `3` | A critical finding occurred |

Warnings and critical findings are useful signals, not necessarily toolkit
bugs. For example, available updates produce exit code `2`.

## Module Options

```text
lat health [--disk-warning 85]
lat patch [--confirm] [--verbose]
lat services [--failed | --name SERVICE | --restart SERVICE]
lat security
lat users [--audit]
lat backup [--path PATH ...] [--max-age-days 2]
lat report [--disk-warning 85] [--backup-path PATH] [--max-age-days 2]
```

Global options may appear after the command alongside module options.

## Project Layout

```text
bin/          CLI entrypoint
lib/          inventory, SSH execution, output, and common helpers
modules/      admin workflow modules
inventory/    host inventory
scripts/      development checks
tests/        Bats tests
```

## Scope

Version 0.1 targets Ubuntu/Debian systems using Bash 4+, systemd, apt, and
standard OpenSSH. It is intentionally agentless and does not replace a full
configuration-management platform.
