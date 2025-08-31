# Requirements for SS DB Tool

## Overview
A Bash script tool for local database backup and restore supporting PostgreSQL, MySQL, and MariaDB.

## Supported Databases
- PostgreSQL
- MySQL
- MariaDB

## Required Tools
- PostgreSQL: pg_dump, pg_restore
- MySQL/MariaDB: mysqldump, mysql
- Compression: gzip, bzip2, xz (for --compress option)
- Other: timeout (for --timeout option)

## Subcommands
- setup: Check and install pg_dump, pg_restore, mysqldump, mysql if not present (does not perform version updates).
- update: Check and update installed pg_dump, pg_restore, mysqldump, mysql (does not install new tools).
- backup: Use pg_dump or mysqldump to create backups.
- restore: Use pg_restore or mysql to restore backups.
- help: Display help message.
- version: Display version info of the tool only.

## Options
- -h/--host: Hostname
- -P/--port: Port
- -u/--user: Username
- -p/--password: Password (use securely, avoid plain text)
- -d/--database: Database name
- -t/--table: Table name
- -D/--db-type: Database type (pg, mysql, mariadb) [auto-detect or infer from hostname/port if not specified]
- -o/--output-dir: Output directory (default: ./backups)
- -f/--output-file: Output file format (default: {timestamp}-{host}-{database}.sql)
- -c/--compress: Compression type (default: gzip; options: none, gzip, bzip2, xz)
- -e/--env: Environment file (default: .env)
- --timeout: Timeout in seconds (default: 10)
- --dry-run: Dry run mode
- --help: Help
- -v/--version: Version of the tool only
- --version-all: Versions of the tool and all managed tools (current installed and latest available)

## Usage Examples
- Backup: `./ssdb.sh backup -h localhost -u user -d mydb -o ./backups`
- Restore: `./ssdb.sh restore -h localhost -u user -d mydb -f backup.sql`

## Key Concerns
- Security: Passwords can be sourced from `.env`, environment variables, or CLI; avoid logging sensitive info.
- Error Handling: Implement timeouts and graceful failures.
- Testability: Ensure functions are pure and dependencies are injectable.
- Separation of Concerns: Isolate DB operations, file handling, and logging.

## Configuration (.env)
- Allowed keys loaded from `.env`: `HOST, PORT, USER, PASSWORD, DATABASE, TABLE, DB_TYPE, OUTPUT_DIR, OUTPUT_FILE, COMPRESS, TIMEOUT`.
- Precedence: Environment variables > CLI > .env. In CI, override via `SSDB_PASSWORD`, etc.
- `.env` is `.gitignore`d; set file permission to 600 if needed.

### How to create .env
1. Copy `.env.example` to `.env`.
2. Replace sample values with your real connection settings.
