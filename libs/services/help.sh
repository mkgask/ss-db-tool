#!/usr/bin/env bash

# Low-level help formatting

format_help_text() {
	cat << 'EOF'
SS DB Tool

Subcommands:
  setup        Install missing database client tools (no updates)
  update       Update installed database client tools (no new installs)
  backup       Create a database backup
  restore      Restore a database from backup
  help         Show this help
  version      Show tool version

Options:
  -h, --host            Hostname
  -P, --port            Port
  -u, --user            Username
  -p, --password        Password (beware shell history)
  -d, --database        Database name
  -D, --db-type         Database type: pg|mysql|mariadb (auto-detect if omitted)
  -t, --table           Table name
  -o, --output-dir      Output directory (default: ./backups)
  -f, --output-file     Output filename pattern (strftime, default: %Y%m%d-%H%M%S-host-db.sql)
  -c, --compress        Compression: none|gzip|bzip2|xz (default: gzip)
  -e, --env             Env file (default: .env)
      --timeout         Timeout seconds (default: 10)
      --dry-run         Dry-run mode
      --version-all     Show versions of tool and managed tools
  -v, --version         Show tool version and exit
      --help            Show this help and exit
EOF
}

display_help() {
	format_help_text
}
