# Detailed Design for SS DB Tool

## Architecture Overview

### Unix Philosophy
- Do one thing and do it well.
- Make programs that can work together.
- Write programs that handle text streams as universal interfaces.

### Project Principles
- The tool follows a modular Bash script architecture with separation of concerns.
- The root script `ssdb.sh` handles argument parsing and dispatches to subcommands.
- Core logic is split into libraries in the `libs/` directory for maintainability and testability.
- All functions should be testable to the greatest extent possible.
- **Separation of Concerns**: Each lib handles one aspect (infra, services, utils).
- **Testability**: Functions are pure where possible; dependencies injected.
- **Security**: Passwords not logged; use secure prompts.
- **Process Lock Management**: Prevent concurrent execution of ssdb.sh processes using lockfile mechanism.
- **Temporary File Management**: Handle temporary files securely with proper cleanup and permissions.
- **Error Handling**: Use timeouts; log errors with colors; exit gracefully; implement signal handling for clean shutdown.
- **Signal Handling**: Implement handlers for SIGTERM, SIGINT, and SIGHUP to ensure graceful cleanup of resources.
- **Logging**: Console-based with ANSI colors for visibility (Info: Green, indented; Error: Red, bold; Warning: Yellow).
- **Extensibility**: Easy to add new DB types or subcommands by extending services.

## File Structure
```
ss-db-tool/
├── ssdb.sh          # Main entry point: argument parsing and dispatch
├── libs/
│   ├── infrastructure/
│   │   ├── db_pg.sh          # PostgreSQL DB connections and operations
│   │   ├── db_mysql_mariadb.sh  # MySQL/MariaDB DB connections and operations
│   │   ├── env.sh            # Environment variable handling and password security
│   │   ├── package.sh        # Package manager integration (detect, package names, versions, install/update)
│   │   ├── package_apt.sh    # Package operations using apt
│   │   └── package_yum.sh    # Package operations using yum/dnf
│   ├── features/
│   │   ├── backup.sh      # High-level logic for backup subcommand
│   │   ├── restore.sh     # High-level logic for restore subcommand
│   │   ├── setup.sh       # High-level logic for setup subcommand
│   │   ├── update.sh      # High-level logic for update subcommand
│   │   ├── help.sh        # High-level logic for help subcommand
│   │   └── version.sh     # High-level logic for version subcommands
│   ├── services/
│   │   ├── backup.sh      # Low-level functions for backup operations
│   │   ├── restore.sh     # Low-level functions for restore operations
│   │   ├── setup.sh       # Low-level functions for tool setup
│   │   ├── update.sh      # Low-level functions for tool updates
│   │   ├── help.sh        # Low-level functions for help display
│   │   └── version.sh     # Low-level functions for version checks
│   └── utilities/
│       ├── log.sh         # Logging functions (console output with colors, indentation)
│       ├── config.sh      # Configuration loading (environment variables, defaults)
│       ├── lockfile.sh    # Process lock management for concurrent execution prevention
│       ├── tempfile.sh    # Temporary file management with secure handling
│       ├── error_handler.sh  # Centralized error handling and recovery mechanisms
│       └── signal_handler.sh # Signal handling for graceful shutdown and cleanup
├── .ai-rules/
│   ├── requirements.md
│   ├── requirements.ja.md
│   ├── design.md
│   └── design.ja.md
└── README.md
```

## Module Responsibilities and Details

### ssdb.sh
- Parse command-line arguments using `getopts`.
- Load libraries from `libs/`.
- Dispatch to appropriate subcommand functions.
- Minimal processing; delegate to services.
- Functions: `parse_args()`, `dispatch_subcommand(subcommand, args)`.

#### Argument Handling
- The tool accepts one subcommand at a time (e.g., setup, backup, restore, etc.), but multiple options can be specified.
- If no subcommand or options are provided, it defaults to displaying help (--help).
- Options are parsed and validated before dispatching to subcommands.
- Options can be specified via command-line arguments or loaded from a .env file if not provided on the command line.
- For security reasons, only specific options are allowed to be loaded from .env (e.g., host, port, user; sensitive information like passwords must be provided securely via prompts or command-line).
- The default behavior to display help if no subcommand or options are provided takes priority over .env values.

#### Priority Order for Options and Subcommands
- Subcommands are mutually exclusive; only one can be executed per invocation.

##### Priority Rules
1. No arguments: display help and exit (takes precedence over any .env content).
2. --version: print tool version and exit.
3. --help: display help and exit.
4. --version-all: display tool and managed tools' versions and exit.
5. --dry-run: enable dry run mode for the subsequent subcommand.
6. Load .env (if present) and import only allowed keys (e.g., host, port, user). Do not load sensitive values (passwords); obtain them via secure prompt or explicit CLI input.
7. Merge options with the rule: Environment variables > CLI values > .env values.
8. Execute the specified subcommand with the final merged options.

##### Processing Flow
- Parse command-line options and the subcommand using getopts.
- Apply the Priority Rules above, in order.

### libs/infrastructure/db_pg.sh
- Handle PostgreSQL-specific DB connections and operations.
- Functions: `connect_pg(host, port, user, password)`, `execute_pg_dump(options)`, `execute_pg_restore(options)`.

### libs/infrastructure/db_mysql_mariadb.sh
- Handle MySQL/MariaDB-specific DB connections and operations.
- Functions: `connect_mysql(host, port, user, password)`, `execute_mysqldump(options)`, `execute_mysql_restore(options)`.

### libs/infrastructure/env.sh
- Manage environment variables and secure password handling.
- Functions: `load_env_vars()`, `prompt_password()`, `secure_password_input()`.

### libs/infrastructure/package.sh
- Package manager integration (detect, package names, versions, install/update).
- Functions: `detect_package_manager()`, `getPackageName(tool_name, pm)`, `get_current_version(tool_name)`, `get_latest_version(tool_name)`, `check_tool_installed(tool_name)`, `install_tool(tool_name)`, `update_tool(tool_name)`, `displayVersionList(tools_array)`.

### libs/infrastructure/package_apt.sh
- APT package manager specific operations for Debian/Ubuntu systems.
- Provides version checking, installation, and update functionality using apt-cache and apt-get.
- Includes package name resolution for database tools (e.g., postgresql-client, default-mysql-client).
- Functions: `checkVersionApt(tool)`, `installWithApt(tool)`, `updateWithApt(tool)`, `getLatestVersionApt(tool)`, `resolveAptPackageForTool(tool)`, `getLatestVersionForToolApt(tool)`.

### libs/infrastructure/package_yum.sh
- YUM/DNF package manager specific operations for RHEL/CentOS/Fedora systems.
- Provides version checking, installation, and update functionality using yum/dnf commands.
- Auto-detects dnf availability and uses it when available, falls back to yum.
- Functions: `checkVersionYum(tool)`, `installWithYum(tool)`, `updateWithYum(tool)`, `getLatestVersionYum(tool)`.

### libs/features/backup.sh
- High-level logic for backup subcommand: Orchestrate backup process, validate options, call services/backup.sh.
- Functions: `backup_feature(options_array)`.

### libs/features/restore.sh
- High-level logic for restore subcommand: Orchestrate restore process, validate options, call services/restore.sh.
- Functions: `restore_feature(options_array)`.

### libs/features/setup.sh
- High-level logic for setup subcommand: Orchestrate tool installation, call services/setup.sh.
- Before installation: Display a list of managed tools with current and latest versions, highlight tools needing installation.
- Prompt user for confirmation to proceed with installation; allow cancellation if using another package manager.
- Functions: `setup_feature()`.

### libs/features/update.sh
- High-level logic for update subcommand: Orchestrate tool updates, call services/update.sh.
- Before update: Display a list of managed tools with current and latest versions, highlight tools needing updates.
- Prompt user for confirmation to proceed with updates; allow cancellation if using another package manager.
- Functions: `update_feature()`.

### libs/features/help.sh
- High-level logic for help subcommand: Display help, call services/help.sh.
- Functions: `help_feature()`.

### libs/features/version.sh
- High-level logic for version subcommands: Display versions, call services/version.sh.
- Functions: `version_feature()`, `version_all_feature()`.

### libs/services/backup.sh
- Low-level functions for backup: Execute pg_dump/mysqldump, handle compression.
- Functions: `perform_backup(db_type, options)`, `compress_file(file_path, type)`.

### libs/services/restore.sh
- Low-level functions for restore: Execute pg_restore/mysql, handle decompression.
- Functions: `perform_restore(db_type, options)`, `decompress_file(file_path)`.

### libs/services/setup.sh
- Low-level functions for setup: Install tools if missing.
- Functions: `install_missing_tools()`, `check_tool_installed(tool_name)`.

### libs/services/update.sh
- Low-level functions for update: Update installed tools.
- Functions: `update_tools()`, `get_latest_version(tool_name)`.

### libs/services/help.sh
- Low-level functions for help: Format and output help text.
- Functions: `format_help_text()`, `display_help()`.

### libs/services/version.sh
- Low-level functions for version: Check tool versions (current and latest).
- Functions: `get_tool_version(tool_name)`, `get_latest_tool_version(tool_name)`, `display_versions()`.

### libs/utilities/log.sh
- Logging: Console output with colors (e.g., green for success, red for errors) and indentation.
- Formatting: Indent logs for readability (e.g., nested operations).
- Utility functions: Timestamp generation, timeout handling.
- Additional functions for dependencies: `display_version_list(tools_array)`, `prompt_confirmation(message)`, `validate_options(options)`.
- Functions: `log_info(message, indent_level)`, `colorize(text, color)`, `generate_timestamp()`, `display_version_list()`, `prompt_confirmation()`, `validate_options()`.

### libs/utilities/config.sh
- Load configurations from files or environment variables.
- Set defaults for options (e.g., output-dir=./backups, timeout=10).
- Validate configurations and parse environment files (.env).
- Do not handle password retrieval; that is managed by infrastructure for security.
- .env file loading: Implemented using a custom function `parse_env_file(file_path)` that reads and exports variables, without relying on external tools.
- Functions: `load_config()`, `parse_env_file(file_path)`, `set_defaults()`, `validate_config()`.

### libs/utilities/lockfile.sh
- Process lock management for concurrent execution prevention.
- Prevents multiple ssdb.sh processes from running simultaneously.
- Functions: `acquire_lock()`, `release_lock()`, `cleanup_lock()`, `check_lock_exists()`.

### libs/utilities/tempfile.sh
- Temporary file management with secure handling.
- Manages temporary files for backup/restore operations with proper permissions and cleanup.
- Functions: `create_temp_file()`, `create_temp_dir()`, `cleanup_temp_files()`, `secure_temp_permissions()`.

### libs/utilities/error_handler.sh
- Centralized error handling and recovery mechanisms.
- Implements retry logic, timeout handling, and graceful error recovery.
- Functions: `handle_db_error()`, `retry_with_backoff()`, `handle_timeout()`, `validate_prerequisites()`.

### libs/utilities/signal_handler.sh
- Signal handling for graceful shutdown and cleanup.
- Implements handlers for SIGTERM, SIGINT, SIGHUP, and EXIT traps.
- Functions: `setup_signal_handlers()`, `cleanup_on_exit()`, `handle_interrupt()`, `handle_termination()`.

## Function Dependencies

### Setup Subcommand Dependency Tree
- `setup_feature()` (libs/features/setup.sh)
  - Calls `display_version_list()` (libs/utilities/log.sh) to show current and latest versions
  - Calls `prompt_confirmation()` (libs/utilities/log.sh) for user confirmation
  - Calls `install_missing_tools()` (libs/services/setup.sh)
    - Calls `check_tool_installed(tool_name)` (libs/infrastructure/package.sh)
    - Calls `install_tool(tool_name)` (libs/infrastructure/package.sh)
      - Calls `detect_package_manager()` (libs/infrastructure/package.sh)
      - Calls `install_with_apt()` or `install_with_yum()` (libs/infrastructure/package_apt.sh or package_yum.sh)

### Update Subcommand Dependency Tree
- `update_feature()` (libs/features/update.sh)
  - Calls `display_version_list()` (libs/utilities/log.sh) to show current and latest versions
  - Calls `prompt_confirmation()` (libs/utilities/log.sh) for user confirmation
  - Calls `update_tools()` (libs/services/update.sh)
    - Calls `get_latest_version(tool_name)` (libs/infrastructure/package.sh)
    - Calls `update_tool(tool_name)` (libs/infrastructure/package.sh)
      - Calls `detect_package_manager()` (libs/infrastructure/package.sh)
      - Calls `update_with_apt()` or `update_with_yum()` (libs/infrastructure/package_apt.sh or package_yum.sh)

### Backup Subcommand Dependency Tree
- `backup_feature(options_array)` (libs/features/backup.sh)
  - Calls `validate_options(options)` (libs/utilities/log.sh)
  - Calls `perform_backup(db_type, options)` (libs/services/backup.sh)
    - Calls `connect_db()` (libs/infrastructure/db_pg.sh or db_mysql_mariadb.sh)
    - Calls `execute_dump()` (libs/infrastructure/db_pg.sh or db_mysql_mariadb.sh)
    - Calls `compress_file()` (libs/services/backup.sh)

### Restore Subcommand Dependency Tree
- `restore_feature(options_array)` (libs/features/restore.sh)
  - Calls `validate_options(options)` (libs/utilities/log.sh)
  - Calls `perform_restore(db_type, options)` (libs/services/restore.sh)
    - Calls `connect_db()` (libs/infrastructure/db_pg.sh or db_mysql_mariadb.sh)
    - Calls `execute_restore()` (libs/infrastructure/db_pg.sh or db_mysql_mariadb.sh)
    - Calls `decompress_file()` (libs/services/restore.sh)

### Version Subcommand Dependency Tree
- `version_feature()` (libs/features/version.sh)
  - Calls `get_tool_version(tool_name)` (libs/services/version.sh)
- `version_all_feature()` (libs/features/version.sh)
  - Calls `display_versions()` (libs/services/version.sh)
    - Calls `get_current_version()` and `get_latest_version()` (libs/infrastructure/package.sh)

### Help Subcommand Dependency Tree
- `help_feature()` (libs/features/help.sh)
  - Calls `display_help()` (libs/services/help.sh)
    - Calls `format_help_text()` (libs/services/help.sh)

## Temporary File Management
The following operations require temporary files and must be handled securely:

### Backup Operations
- **Uncompressed dumps**: Before compression, pg_dump/mysqldump creates temporary files that need secure handling.
- **Intermediate compression**: During compression operations, temporary files are created.
- **File permissions**: Set restrictive permissions (600) on all temporary files.
- **Cleanup strategy**: Ensure cleanup on normal exit, error conditions, and signal interruption.

### Restore Operations
- **Decompressed files**: When restoring from compressed backups, temporary decompressed files are created.
- **Staging area**: Temporary directory for file preparation before restore.

### Temporary File Guidelines
- Use `/tmp/ssdb-$PID-$RANDOM` pattern for temporary file naming.
- Set umask 077 before creating temporary files.
- Register cleanup handlers using trap for EXIT, SIGTERM, SIGINT signals.
- Validate available disk space before creating large temporary files.
- Use secure temporary directory creation with mktemp.

## Error Handling and Signal Management

### Error Handling Strategy
- **Database Connection Errors**: Implement retry logic with exponential backoff.
- **Permission Errors**: Detect and provide clear guidance for resolution.
- **Disk Space Errors**: Check available space before operations and handle gracefully.
- **Network Timeouts**: Configurable timeout values with appropriate defaults.
- **Validation Errors**: Early validation of all inputs and configurations.

### Signal Handling Implementation
- **SIGTERM/SIGINT**: Graceful shutdown with cleanup of temporary files and database connections.
- **SIGHUP**: Reload configuration if applicable.
- **EXIT trap**: Always triggered cleanup regardless of exit method.
- **Error trap**: Capture and log unexpected errors with context.

### Recovery Mechanisms
- **Partial backup recovery**: Continue or restart interrupted backup operations.
- **Connection loss handling**: Automatic reconnection attempts with configurable limits.
- **Resource cleanup**: Ensure all temporary files, connections, and locks are released.

## Dependencies
- Bash 4+
- Standard tools: pg_dump, mysqldump, etc. (installed via setup)
- No external libs; pure Bash for portability.
