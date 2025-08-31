# Test Specification for SS DB Tool

## Introduction

This document provides a comprehensive test specification for the SS DB Tool, a Bash script designed for local database backup and restore operations supporting PostgreSQL, MySQL, and MariaDB. The specification is based on the requirements outlined in `requirements.md` and the design details in `design.md`.

The primary goal of this test specification is to ensure the tool's reliability, security, and functionality across all supported subcommands and options. Tests are structured to cover unit, integration, and system levels, emphasizing testability, separation of concerns, and error handling as per the design principles.

## Test Scope

The test scope includes:
- **Unit Tests**: Testing individual functions in isolation, focusing on pure functions and dependency injection.
- **Integration Tests**: Testing interactions between modules, such as subcommand dispatching and service calls.
- **System Tests**: End-to-end testing of complete workflows, including database operations.
- **Security Tests**: Verifying password handling, logging avoidance, and secure input.
- **Performance Tests**: Basic checks for timeouts and resource usage.
- **Edge Case Tests**: Handling invalid inputs, missing tools, and error conditions.

Out of scope: Testing external tools like `pg_dump` or `mysqldump` themselves; assuming they are correctly installed and functional.

## Test Strategy

- **Test Levels**:
  - Unit: Test functions in `libs/` modules using mock dependencies.
  - Integration: Test subcommand flows from `ssdb.sh` to services.
  - System: Full script execution with real databases (use test instances).
- **Test Types**:
  - Functional: Verify correct behavior for each subcommand and option.
  - Non-Functional: Security, error handling, timeouts.
- **Tools**: Use `bashunit` or similar Bash testing framework for unit tests. Manual scripts for integration/system tests.
- **Environment**: Isolated test environment with mock databases to avoid affecting production data.
- **Data**: Use synthetic test data for backups/restores.
- **Automation**: Aim for automated unit tests; semi-automated for higher levels.

## Test Cases

### 1. Setup Subcommand

#### Unit Tests
- `check_tool_installed(tool_name)`: Verify detection of installed tools (e.g., `pg_dump`).
- `install_tool(tool_name)`: Mock package manager calls and verify installation commands.
- `display_version_list()`: Test output formatting for current vs. latest versions.
- `prompt_confirmation()`: Simulate user input (yes/no) and verify return values.

#### Integration Tests
- Full setup flow: Parse args, display versions, prompt confirmation, install tools.
- Test with apt/yum detection.
- Test cancellation on user denial.

#### System Tests
- Run `./ssdb.sh setup` on a clean system and verify tools are installed.
- Test with pre-installed tools (should skip installation).
- Test dry-run (simulate installation without actual changes).

#### Edge Cases
- Unsupported package manager.
- Installation failure (e.g., network issues).
- Partial tool installation.

### 2. Update Subcommand

#### Unit Tests
- `get_latest_version(tool_name)`: Mock version checks and verify parsing.
- `update_tool(tool_name)`: Test update commands for apt/yum.
- Similar to setup for display and confirmation.

#### Integration Tests
- Full update flow: Check versions, display list, prompt, update.
- Test when no updates are needed.

#### System Tests
- Run `./ssdb.sh update` and verify tools are updated.
- Test dry-run (simulate update without actual changes).

#### Edge Cases
- Update failure.
- Version check errors.

### 3. Backup Subcommand

#### Unit Tests
- `perform_backup(db_type, options)`: Mock DB connections and dump executions.
- `compress_file(file_path, type)`: Test compression with gzip/bzip2/xz.
- `validate_options(options)`: Test option parsing and validation.

#### Integration Tests
- Backup flow: Validate options, connect DB, execute dump, compress.
- Test for PostgreSQL and MySQL/MariaDB separately.

#### System Tests
- End-to-end backup: Create test DB, run backup, verify output file.
- Test all compression types.
- Test dry-run (no actual backup).

#### Edge Cases
- Invalid DB credentials.
- Timeout during dump.
- Missing output directory.
- Table-specific backup.

### 4. Restore Subcommand

#### Unit Tests
- `perform_restore(db_type, options)`: Mock restore executions.
- `decompress_file(file_path)`: Test decompression.
- Similar validation as backup.

#### Integration Tests
- Restore flow: Validate, connect, execute restore, decompress if needed.

#### System Tests
- Restore from backup file and verify DB state.
- Test with compressed files.
- Test dry-run (no actual restore).

#### Edge Cases
- Corrupted backup file.
- Restore to non-existent DB.
- Timeout during restore.

### 5. Version Subcommand

#### Unit Tests
- `get_tool_version(tool_name)`: Mock version output parsing.
- `display_versions()`: Test formatting for tool and all versions.

#### Integration Tests
- Version display for tool only and all tools.

#### System Tests
- Run `./ssdb.sh version` and `./ssdb.sh --version-all`.

#### Edge Cases
- Tool not installed (version unknown).

### 6. Help Subcommand

#### Unit Tests
- `format_help_text()`: Test help text generation.
- `display_help()`: Verify output.

#### Integration Tests
- Help display flow.

#### System Tests
- Run `./ssdb.sh help` or `./ssdb.sh --help`.

#### Edge Cases
- No additional cases.

### 7. General Options and Security

#### Unit Tests
- `load_env_vars()`: Test .env file parsing.
- `prompt_password()`: Mock secure input.
- `secure_password_input()`: Verify no logging of passwords.

#### Integration Tests
- Option parsing in `ssdb.sh`.
- Environment file loading.
- Options merging order: Verify Environment variables > CLI values > .env values.

#### System Tests
- Test password prompts (avoid plain text).
- Test timeout option.
- Verify no sensitive info in logs.
- Verify options merging order across sources (env > CLI > .env) in end-to-end runs.

#### Edge Cases
- Invalid .env file.
- Missing required options.

### 9. Process Lock Management (Lockfile)

#### Unit Tests
- `acquire_lock()`: Creates lockfile atomically when none exists; returns error when already present.
- `check_lock_exists()`: Detects existing lockfile accurately.
- `release_lock()`: Removes lockfile and returns success.
- `cleanup_lock()`: Idempotent removal (no error if absent).

#### Integration Tests
- Concurrent invocation: Start a long-running subcommand (e.g., backup with sleep/mock); attempt second invocation and assert immediate, clear error with no side effects.
- Lock lifecycle: Ensure lockfile exists only during execution and is removed on normal exit.

#### System Tests
- Signal termination during operation (SIGINT/SIGTERM): Verify lockfile is removed by cleanup handlers.
- Dry-run: Ensure lock is still enforced (prevents concurrent dry-run as well).

#### Edge Cases
- Non-writable lock directory: Clear error message and exit.
- Stale lock detection policy: If implemented, verify cleanup of orphaned lock; if not, document manual removal guidance.

### 10. Temporary File Management

#### Unit Tests
- `create_temp_file()`: Creates file under secure pattern `/tmp/ssdb-$PID-$RANDOM` with permissions 600.
- `create_temp_dir()`: Creates directory with permissions 700 and unique path.
- `secure_temp_permissions()`: Enforces umask 077 and corrects permissions when needed.
- `cleanup_temp_files()`: Removes all registered temp files/dirs; idempotent behavior.

#### Integration Tests
- Backup flow: Uncompressed dump followed by compression uses temp files with 600 perms; all temp artifacts removed on success.
- Restore flow: Compressed input is decompressed to temp staging dir; cleanup on success.
- Disk space check: Pre-flight validation prevents operation when insufficient free space.

#### System Tests
- Normal exit: No temp artifacts remain.
- Interrupted by SIGINT/SIGTERM: Temp artifacts removed by traps.
- Verify umask 077 is set prior to temp creation.

#### Edge Cases
- `mktemp` unavailable: Graceful error via `validate_prerequisites()`.
- Disk full condition during dump/compress/decompress: Clear error and cleanup.

### 11. Signal Handling

#### Unit Tests
- `setup_signal_handlers()`: Registers traps for SIGTERM, SIGINT, SIGHUP, and EXIT.
- `cleanup_on_exit()`: Performs full cleanup (lockfile, temp files) without side effects.
- `handle_interrupt()`: Logs warn and exits with non-zero code.
- `handle_termination()`: Logs error and exits with non-zero code.

#### Integration Tests
- Send SIGINT to a running backup: Verify graceful termination, cleanup, and clear messaging.
- Send SIGTERM to a running restore: Same expectations as above.
- Send SIGHUP during long-running op: Configuration reload behavior if applicable; otherwise ensure no crash.
- EXIT trap: Always invoked even on error paths.

#### System Tests
- End-to-end: Start a long-running operation, send signals using `kill -s`, assert proper exit codes, logs, and resource cleanup.

#### Edge Cases
- Re-entrant signals (signal arriving during cleanup): Ensure handlers are defensive and idempotent.
- Signals during critical section (e.g., moving files): No partial artifacts left behind.

### 12. Centralized Error Handling and Recovery

#### Unit Tests
- `handle_db_error()`: Classifies and formats DB errors without leaking sensitive info.
- `retry_with_backoff()`: Implements exponential backoff with max attempts; respects cancellation.
- `handle_timeout()`: Interprets timeout exit codes (e.g., 124) and surfaces actionable message.
- `validate_prerequisites()`: Detects missing external tools (`pg_dump`, `mysqldump`, compression tools, `timeout`).

#### Integration Tests
- Transient DB connection failure: First N attempts fail, then succeed; verify backoff intervals and final success.
- Timeout path: Force dump/restore to exceed `--timeout` and assert correct abort and cleanup.
- Permission errors (output dir not writable): Clear error and no artifacts.

#### System Tests
- Network hiccup simulation for remote host: Verify retry and final outcome honoring limits.
- Partial backup recovery policy: If supported, verify resume/retry behavior; if not, verify clean abort.

#### Edge Cases
- Unknown error types: Fall back to generic handler with guidance.
- Logging format: Errors in red, bold; warnings in yellow; info in green and indented.

### 13. Filesystem Utilities

#### Unit Tests
- `create_directory(path)`: Creates missing dirs; no-op if exists.
- `copy_file(src, dst)`: Copies and preserves content; handles errors.
- `move_file(src, dst)`: Atomic move where possible; fallback behavior verified.
- `remove_file(path)`: Idempotent deletion.
- `check_file_exists(path)`: Accurate existence check.
- `get_file_size(path)`: Returns correct size; errors on missing file.

#### Edge Cases
- Permission denied scenarios for each operation: Proper error propagation and logging.
- Large files: `get_file_size()` handles large values.

## Test Environment Setup

- **OS**: Linux (Ubuntu/Debian for apt, CentOS/RHEL for yum).
- **Dependencies**: Bash 4+, PostgreSQL/MySQL clients, compression tools.
- **Databases**: Set up test instances of PostgreSQL and MySQL with sample data.
- **Tools**: Install `bashunit` for unit tests.
- **Isolation**: Use Docker or VMs for system tests to avoid conflicts.

## Test Execution Procedure

1. **Preparation**: Set up test environment and databases.
2. **Unit Tests**: Run `bashunit` on individual functions.
3. **Integration Tests**: Execute subcommand scripts with mocks.
4. **System Tests**: Run full script against test DBs.
5. **Reporting**: Log results, capture screenshots/logs for failures.

## Test Criteria

- **Pass/Fail**:
  - Unit: All assertions pass.
  - Integration/System: Expected output/behavior matches.
- **Coverage**: Aim for 80%+ code coverage in unit tests.
- **Regression**: Re-run all tests after changes.
- **Defects**: Log bugs with steps to reproduce.

## Risks and Mitigations

- **Risk**: External tool failures (e.g., DB connection issues).
  - Mitigation: Use mocks for unit tests; controlled test DBs.
- **Risk**: Security vulnerabilities in password handling.
  - Mitigation: Manual security audits and avoid logging.

This specification ensures the SS DB Tool is thoroughly tested, aligning with its modular design and key concerns for security and testability.

### 8. Argument Handling and Priority Order

#### Unit Tests
- `parse_args()`: Test argument parsing with various options and subcommands, ensuring correct parsing of single subcommand and multiple options.
- `dispatch_subcommand(subcommand, args)`: Test dispatching to the appropriate subcommand function based on parsed arguments.

#### Integration Tests
- Full argument parsing and dispatch flow: Parse args, validate options, dispatch to subcommand.
- Test priority order: Verify --version displays version and exits immediately; --help displays help and exits; --version-all displays all versions; --dry-run performs dry run; then processes subcommand.
- Test mutual exclusivity of subcommands.

#### System Tests
- Run `./ssdb.sh` with no arguments: Should default to displaying help.
- Run with --version: Display tool version and exit.
- Run with --help: Display help and exit.
- Run with --version-all: Display versions of tool and managed tools.
- Run with --dry-run and a subcommand: Perform dry run without actual execution.
- Run with valid subcommand and options: Execute the subcommand.
- Test combinations ensuring priority order is respected.

#### Edge Cases
- Invalid subcommand: Display error and help.
- Conflicting options: Handle gracefully, perhaps error or prioritize.
- Multiple subcommands: Error as they are mutually exclusive.
- Invalid options: Display error and help.
