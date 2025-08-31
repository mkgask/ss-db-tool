# SS DB Tool – Task Status

## Completed
- Project scaffold per design
  - ssdb.sh (args parsing, priority rules, dispatch, lock, signals, env merge, dry-run)
  - libs/utilities (log, error_handler, config, lockfile, tempfile, signal_handler)
  - libs/infrastructure (filesystem, env, version, version_apt, version_yum, install_update, db_pg, db_mysql_mariadb)
  - libs/services (backup, restore, setup, update, help, version)
  - libs/features (backup, restore, setup, update, help, version)
- Argument handling and priorities
  - No-args => help (precedence over .env)
  - --version, --help, --version-all short-circuit
  - --dry-run propagation to features
  - .env loading with allowlist keys only (no password)
  - Merge order: Env > CLI > .env
  - Port short option uses -P to avoid -p(password) clash; long options unchanged
- Security
  - Password secure prompt when user provided and password absent
  - No sensitive logging
- Logging and UX
  - ANSI colors (info green, warn yellow, error bold red), basic indentation
  - Help text and version output (version-all includes tool version)
- Process/OS concerns
  - Lockfile-based mutual exclusion
  - Secure tempfile management (umask 077, mktemp with PID/RANDOM, cleanup registry)
  - Signal handling (INT, TERM, HUP, ERR, EXIT) with graceful cleanup
  - Centralized error helpers (retry/backoff, timeout handling 124, prerequisite checks)
- Backup/Restore features
  - PostgreSQL (pg_dump/psql) and MySQL/MariaDB (mysqldump/mysql)
  - Compression: none/gzip/bzip2/xz with prereq checks
  - Decompression for restore; basic disk space preflight
  - Timeout support via GNU timeout
  - Enhanced dry-run: performs all validation checks (connection, disk space, file existence) without actual operations
- Setup/Update flows
  - Package manager detection (apt/dnf/yum); unsupported PM reported
  - setup installs only missing tools; update updates only installed tools
  - Version list display before actions; confirmation prompts
  - Dry-run support for setup/update operations
- Tests and docs
  - Minimal test runner and unit tests: utilities, backup, restore, args, meta, lockfile, tempfile, signal
  - Enhanced test coverage: argument priority order, error/signal handling, backup/restore deeper scenarios
  - Test mode implementation: SSDB_TEST_MODE environment variable prevents actual system operations
  - README quick start and notes

- Output filename default unified to .sql pattern
- Implementation issues fixed
  - libs/infrastructure/package.sh: Fixed syntax errors in get_latest_version case statement
  - libs/utilities/error_handler.sh: Enhanced handleDbError with error classification and actionable guidance
  - libs/infrastructure/db_pg.sh: Implemented real connectPg with connection verification
  - libs/infrastructure/db_mysql_mariadb.sh: Implemented real connectMysql with connection verification
  - versionAllFeature: Fixed undefined variable reference, now uses hardcoded version
  - Install/update: Added proper package name mapping (postgresql-client, mysql-client, etc.)
  - Version display: Added highlighting for tools needing install/update with color coding
  - Backup/restore: Added connection testing and enhanced error handling with stderr capture


## Remaining (Must Do)
- None - Core implementation and testing complete!
  

## Suggested (Nice To Have)
- Add explicit --db-type=pg|mysql option to avoid auto-detection ambiguity
- Stale lock detection and guidance (PID verification or TTL); document manual removal policy
- More robust disk space estimation (based on DB size estimate or user-provided threshold)
- Cross-platform temp/lock dirs configurable via environment (e.g., respect TMP/TEMP on Windows bash)
- Rich help: examples per DB type, environment variable matrix, .env schema
- CI script to run tests and basic shellcheck/static lint
- Improved logging indentation by scoped context (push/pop indent)
