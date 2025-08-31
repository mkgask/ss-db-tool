# SS DB Tool 詳細設計書

## アーキテクチャ概要

### Unix哲学に則る
- 一つのことをうまくやる。
- 他のツールとの連携可能なプログラムにする。
- 普遍的なインターフェースであるテキストストリームを扱うプログラムを書く。

### プロジェクト方針
- ツールは関心事の分離を重視したモジュラーなBashスクリプトアーキテクチャを採用。
- ルートスクリプト `ssdb.sh` が引数解### Updateサブコマンド依存関係ツリー
- `update_feature()` (libs/features/update.sh)
  - `display_version_list()` (libs/utilities/log.sh) を呼び出して現在のバージョンと最新バージョンを表示
  - `prompt_confirmation()` (libs/utilities/log.sh) を呼び出してユーザー確認
  - `update_tools()` (libs/services/update.sh) を呼び出し
    - `get_latest_version(tool_name)` (libs/infrastructure/package.sh) を呼び出し
    - `update_tool(tool_name)` (libs/infrastructure/package.sh) を呼び出し
      - `detect_package_manager()` (libs/infrastructure/package.sh) を呼び出し
      - `update_with_apt()` または `update_with_yum()` (libs/infrastructure/package_apt.sh または package_yum.sh) を呼び出し
- コアロジックは `libs/` ディレクトリのライブラリに分割し、メンテナンス性とテスタビリティを確保。
- すべての関数は可能な限りテスト可能であること。
- **関心の分離**: 各ライブラリが一つの側面を担当（インフラ、サービス、ユーティリティ）。
- **テスタビリティ**: 可能な限り純粋関数; 依存注入。
- **セキュリティ**: パスワードをログに含めない; 安全なプロンプト使用。
- **プロセスロック管理**: ロックファイル機構を使用してssdb.shプロセスの同時実行を防止。
- **一時ファイル管理**: 適切なクリーンアップと権限で一時ファイルを安全に処理。
- **エラーハンドリング**: タイムアウト使用; 色付きでエラーログ; 優雅な終了; クリーンシャットダウンのための信号処理を実装。
- **信号処理**: リソースの優雅なクリーンアップを保証するためにSIGTERM、SIGINT、SIGHUPのハンドラーを実装。
- **ロギング**: コンソールベースでANSI色を使用した可視性（情報: 緑、インデント; エラー: 赤、太字; 警告: 黄）。
- **拡張性**: 新しいDBタイプやサブコマンドをサービス拡張で容易に追加可能。

## ファイル構造
```
ss-db-tool/
├── ssdb.sh          # メインエントリポイント: 引数解析とディスパッチ
├── libs/
│   ├── infrastructure/
│   │   ├── db_pg.sh          # PostgreSQL DB接続と操作
│   │   ├── db_mysql_mariadb.sh  # MySQL/MariaDB DB接続と操作
│   │   ├── env.sh            # 環境変数扱いとパスワードセキュリティ
│   │   ├── package.sh        # パッケージマネージャ統合（検出、パッケージ名、バージョン、インストール/アップデート）
│   │   ├── package_apt.sh    # aptを使用したパッケージ操作
│   │   └── package_yum.sh    # yum/dnfを使用したパッケージ操作
│   ├── features/
│   │   ├── backup.sh      # backupサブコマンドの高レベルロジック
│   │   ├── restore.sh     # restoreサブコマンドの高レベルロジック
│   │   ├── setup.sh       # setupサブコマンドの高レベルロジック
│   │   ├── update.sh      # updateサブコマンドの高レベルロジック
│   │   ├── help.sh        # helpサブコマンドの高レベルロジック
│   │   └── version.sh     # versionサブコマンドの高レベルロジック
│   ├── services/
│   │   ├── backup.sh      # バックアップ操作の低レベル機能
│   │   ├── restore.sh     # リストア操作の低レベル機能
│   │   ├── setup.sh       # ツールセットアップの低レベル機能
│   │   ├── update.sh      # ツール更新の低レベル機能
│   │   ├── help.sh        # ヘルプ表示の低レベル機能
│   │   └── version.sh     # バージョンチェックの低レベル機能
│   └── utilities/
│       ├── log.sh         # ログ機能（色付きコンソール出力、インデント）
│       ├── config.sh      # 設定読み込み（環境変数、デフォルト値）
│       ├── lockfile.sh    # 同時実行防止のためのプロセスロック管理
│       ├── tempfile.sh    # 一時ファイルの安全な取り扱い
│       ├── error_handler.sh  # 集中化されたエラーハンドリングと復旧機構
│       └── signal_handler.sh # 優雅なシャットダウンとクリーンアップのための信号処理
├── .ai-rules/
│   ├── requirements.md
│   ├── requirements.ja.md
│   ├── design.md
│   └── design.ja.md
└── README.md
```

## モジュールの責任および詳細

### ssdb.sh
- `getopts` を使用したコマンドライン引数の解析。
- `libs/` からのライブラリ読み込み。
- 適切なサブコマンド関数へのディスパッチ。
- 処理を最小限に; サービスに委譲。
- 関数: `parse_args()`, `dispatch_subcommand(subcommand, args)`。

#### 引数の取り扱い
- ツールは一度に一つのサブコマンドのみ受け付ける（例: setup, backup, restore など）が、オプションは複数指定可能。
- サブコマンドやオプションが何も指定されていない場合、デフォルトでヘルプを表示（--help）。
- オプションは解析され、サブコマンドへのディスパッチ前に検証される。
- オプションはコマンドライン引数で指定するか、コマンドラインで指定されていない場合に.envファイルから読み込むことができる。
- セキュリティのため、.envから読み込めるオプションは限定的（例: host, port, user; パスワードなどの機密情報はプロンプトやコマンドラインで安全に提供）。
- サブコマンドやオプションが何も指定されていない場合のデフォルトヘルプ表示は.envの値よりも優先される。

#### サブコマンドとオプションの優先順位
- サブコマンドは相互排他的; 一回の呼び出しで一つしか実行できない。

##### 優先順位ルール
1. 引数なし: ヘルプを表示して終了（.envの内容よりも優先）。
2. --version: ツールのバージョンを表示して終了。
3. --help: ヘルプを表示して終了。
4. --version-all: ツールと管理対象ツールすべてのバージョンを表示して終了。
5. --dry-run: 後続のサブコマンドに対してドライランモードを有効化。
6. .envファイル読み込み（存在する場合）し、許可されたキーのみインポート（例: host, port, user）。機密値（パスワード）は読み込まない; 安全なプロンプトや明示的なCLI入力で取得。
7. オプションをマージ: 環境変数 > CLI値 > .env値。
8. 最終マージされたオプションで指定されたサブコマンドを実行。

##### 処理フロー
- getoptsを使用してコマンドラインオプションとサブコマンドを解析。
- 上記の優先順位ルールを順に適用。

### libs/infrastructure/db_pg.sh
- PostgreSQL固有のDB接続と操作を扱う。
- 関数: `connect_pg(host, port, user, password)`, `execute_pg_dump(options)`, `execute_pg_restore(options)`。

### libs/infrastructure/db_mysql_mariadb.sh
- MySQL/MariaDB固有のDB接続と操作を扱う。
- 関数: `connect_mysql(host, port, user, password)`, `execute_mysqldump(options)`, `execute_mysql_restore(options)`。

### libs/infrastructure/env.sh
- 環境変数の管理と安全なパスワード扱い。
- 関数: `load_env_vars()`, `prompt_password()`, `secure_password_input()`。

### libs/infrastructure/package.sh
- パッケージマネージャ統合（検出、パッケージ名、バージョン、インストール/アップデート）。
- 関数: `detect_package_manager()`, `getPackageName(tool_name, pm)`, `get_current_version(tool_name)`, `get_latest_version(tool_name)`, `check_tool_installed(tool_name)`, `install_tool(tool_name)`, `update_tool(tool_name)`, `displayVersionList(tools_array)`。

### libs/infrastructure/package_apt.sh
- Debian/Ubuntuシステム向けのAPTパッケージマネージャ固有の操作。
- apt-cacheとapt-getを使用したバージョンチェック、インストール、アップデート機能を提供。
- データベースツール用のパッケージ名解決を含む（例: postgresql-client, default-mysql-client）。
- 関数: `checkVersionApt(tool)`, `installWithApt(tool)`, `updateWithApt(tool)`, `getLatestVersionApt(tool)`, `resolveAptPackageForTool(tool)`, `getLatestVersionForToolApt(tool)`。

### libs/infrastructure/package_yum.sh
- RHEL/CentOS/Fedoraシステム向けのYUM/DNFパッケージマネージャ固有の操作。
- yum/dnfコマンドを使用したバージョンチェック、インストール、アップデート機能を提供。
- dnfの利用可能性を自動検出し、利用可能な場合はdnfを使用、そうでなければyumにフォールバック。
- 関数: `checkVersionYum(tool)`, `installWithYum(tool)`, `updateWithYum(tool)`, `getLatestVersionYum(tool)`。

### libs/features/backup.sh
- backupサブコマンドの高レベルロジック: バックアッププロセスをオーケストレーション、オプション検証、services/backup.sh呼び出し。
- 関数: `backup_feature(options_array)`。

### libs/features/restore.sh
- restoreサブコマンドの高レベルロジック: リストアプロセスをオーケストレーション、オプション検証、services/restore.sh呼び出し。
- 関数: `restore_feature(options_array)`。

### libs/features/setup.sh
- setupサブコマンドの高レベルロジック: ツールインストールをオーケストレーション、services/setup.sh呼び出し。
- インストール前: 管理対象ツールの現在のバージョンと最新バージョンを一覧表示し、インストールが必要なツールを見た目にわかりやすくする。
- ユーザーにインストールを行うかどうか確認を求め、別の管理ツールを使っている場合キャンセルして手動で入れられるように配慮。
- 関数: `setup_feature()`。

### libs/features/update.sh
- updateサブコマンドの高レベルロジック: ツールアップグレードをオーケストレーション、services/update.sh呼び出し。
- アップデート前: 管理対象ツールの現在のバージョンと最新バージョンを一覧表示し、アップデートが必要なツールを見た目にわかりやすくする。
- ユーザーにアップデートを行うかどうか確認を求め、別の管理ツールを使っている場合キャンセルして手動で入れられるように配慮。
- 関数: `update_feature()`。

### libs/features/help.sh
- helpサブコマンドの高レベルロジック: ヘルプ表示、services/help.sh呼び出し。
- 関数: `help_feature()`。

### libs/features/version.sh
- versionサブコマンドの高レベルロジック: バージョン表示、services/version.sh呼び出し。
- 関数: `version_feature()`, `version_all_feature()`。

### libs/services/backup.sh
- backupの低レベル関数: pg_dump/mysqldump実行、圧縮処理。
- 関数: `perform_backup(db_type, options)`, `compress_file(file_path, type)`。

### libs/services/restore.sh
- restoreの低レベル関数: pg_restore/mysql実行、解凍処理。
- 関数: `perform_restore(db_type, options)`, `decompress_file(file_path)`。

### libs/services/setup.sh
- setupの低レベル関数: 不足ツールのインストール。
- 関数: `install_missing_tools()`, `check_tool_installed(tool_name)`。

### libs/services/update.sh
- updateの低レベル関数: インストール済みツールのアップグレード。
- 関数: `update_tools()`, `get_latest_version(tool_name)`。

### libs/services/help.sh
- helpの低レベル関数: ヘルプテキストのフォーマットと出力。
- 関数: `format_help_text()`, `display_help()`。

### libs/services/version.sh
- versionの低レベル関数: ツールバージョン確認（現在のインストール済みと最新）。
- 関数: `get_tool_version(tool_name)`, `get_latest_tool_version(tool_name)`, `display_versions()`。

### libs/utilities/log.sh
- ロギング: コンソール出力に色分け（例: 成功は緑、エラーは赤）とインデント。
- フォーマット: 読みやすさのためのインデント（例: ネストされた操作）。
- ユーティリティ関数: タイムスタンプ生成、timeout処理。
- 依存関係用の追加関数: `display_version_list(tools_array)`, `prompt_confirmation(message)`, `validate_options(options)`。
- 関数: `log_info(message, indent_level)`, `colorize(text, color)`, `generate_timestamp()`, `display_version_list()`, `prompt_confirmation()`, `validate_options()`。

### libs/utilities/config.sh
- ファイルや環境変数からの設定読み込み。
- オプションのデフォルト設定（例: output-dir=./backups, timeout=10）。
- 設定の検証と環境ファイル(.env)の解析。
- パスワード取得は扱わない; セキュリティのためinfrastructureで管理。
- .envファイルの読み込み: 外部ツールを使わず、独自実装の`parse_env_file(file_path)`関数で読み込みとexportを行う。
- 関数: `load_config()`, `parse_env_file(file_path)`, `set_defaults()`, `validate_config()`。

### libs/utilities/lockfile.sh
- 同時実行防止のためのプロセスロック管理。
- 複数のssdb.shプロセスが同時に実行されることを防ぐ。
- 関数: `acquire_lock()`, `release_lock()`, `cleanup_lock()`, `check_lock_exists()`。

### libs/utilities/tempfile.sh
- 一時ファイルの安全な取り扱い。
- バックアップ/リストア操作のための一時ファイルを適切な権限とクリーンアップで管理。
- 関数: `create_temp_file()`, `create_temp_dir()`, `cleanup_temp_files()`, `secure_temp_permissions()`。

### libs/utilities/error_handler.sh
- 集中化されたエラーハンドリングと復旧機構。
- リトライロジック、タイムアウト処理、優雅なエラー復旧を実装。
- 関数: `handle_db_error()`, `retry_with_backoff()`, `handle_timeout()`, `validate_prerequisites()`。

### libs/utilities/signal_handler.sh
- 優雅なシャットダウンとクリーンアップのための信号処理。
- SIGTERM、SIGINT、SIGHUP、EXITトラップのハンドラーを実装。
- 関数: `setup_signal_handlers()`, `cleanup_on_exit()`, `handle_interrupt()`, `handle_termination()`。

## 各関数の繋がり

### Setupサブコマンド依存関係ツリー
- `setup_feature()` (libs/features/setup.sh)
  - `display_version_list()` (libs/utilities/log.sh) を呼び出して現在のバージョンと最新バージョンを表示
  - `prompt_confirmation()` (libs/utilities/log.sh) を呼び出してユーザー確認
  - `install_missing_tools()` (libs/services/setup.sh) を呼び出し
    - `check_tool_installed(tool_name)` (libs/infrastructure/package.sh) を呼び出し
    - `install_tool(tool_name)` (libs/infrastructure/package.sh) を呼び出し
      - `detect_package_manager()` (libs/infrastructure/package.sh) を呼び出し
      - `install_with_apt()` または `install_with_yum()` (libs/infrastructure/package_apt.sh または package_yum.sh) を呼び出し

### Updateサブコマンド依存関係ツリー
- `update_feature()` (libs/features/update.sh)
  - `display_version_list()` (libs/utilities/log.sh) を呼び出して現在のバージョンと最新バージョンを表示
  - `prompt_confirmation()` (libs/utilities/log.sh) を呼び出してユーザー確認
  - `update_tools()` (libs/services/update.sh) を呼び出し
    - `get_latest_version(tool_name)` (libs/infrastructure/package.sh) を呼び出し
    - `update_tool(tool_name)` (libs/infrastructure/package.sh) を呼び出し
      - `detect_package_manager()` (libs/infrastructure/package.sh) を呼び出し
      - `update_with_apt()` または `update_with_yum()` (libs/infrastructure/package_apt.sh または package_yum.sh) を呼び出し

### Backupサブコマンド依存関係ツリー
- `backup_feature(options_array)` (libs/features/backup.sh)
  - `validate_options(options)` (libs/utilities/log.sh) を呼び出し
  - `perform_backup(db_type, options)` (libs/services/backup.sh) を呼び出し
    - `connect_db()` (libs/infrastructure/db_pg.sh または db_mysql_mariadb.sh) を呼び出し
    - `execute_dump()` (libs/infrastructure/db_pg.sh または db_mysql_mariadb.sh) を呼び出し
    - `compress_file()` (libs/services/backup.sh) を呼び出し

### Restoreサブコマンド依存関係ツリー
- `restore_feature(options_array)` (libs/features/restore.sh)
  - `validate_options(options)` (libs/utilities/log.sh) を呼び出し
  - `perform_restore(db_type, options)` (libs/services/restore.sh) を呼び出し
    - `connect_db()` (libs/infrastructure/db_pg.sh または db_mysql_mariadb.sh) を呼び出し
    - `execute_restore()` (libs/infrastructure/db_pg.sh または db_mysql_mariadb.sh) を呼び出し
    - `decompress_file()` (libs/services/restore.sh) を呼び出し

### Versionサブコマンド依存関係ツリー
- `version_feature()` (libs/features/version.sh)
  - `get_tool_version(tool_name)` (libs/services/version.sh) を呼び出し
- `version_all_feature()` (libs/features/version.sh)
  - `display_versions()` (libs/services/version.sh) を呼び出し
    - `get_current_version()` と `get_latest_version()` (libs/infrastructure/package.sh) を呼び出し

### Helpサブコマンド依存関係ツリー
- `help_feature()` (libs/features/help.sh)
  - `display_help()` (libs/services/help.sh) を呼び出し
    - `format_help_text()` (libs/services/help.sh) を呼び出し

## 一時ファイル管理
以下の操作では一時ファイルが必要であり、安全に処理する必要があります：

### バックアップ操作
- **非圧縮ダンプ**: 圧縮前に、pg_dump/mysqldumpは安全な処理が必要な一時ファイルを作成します。
- **中間圧縮**: 圧縮操作中に一時ファイルが作成されます。
- **ファイル権限**: すべての一時ファイルに制限的権限（600）を設定。
- **クリーンアップ戦略**: 正常終了、エラー条件、信号中断時のクリーンアップを保証。

### リストア操作
- **展開ファイル**: 圧縮されたバックアップからリストアする際、一時的な展開ファイルが作成されます。
- **ステージングエリア**: リストア前のファイル準備用一時ディレクトリ。

### 一時ファイルガイドライン
- 一時ファイル命名に `/tmp/ssdb-$PID-$RANDOM` パターンを使用。
- 一時ファイル作成前にumask 077を設定。
- EXIT、SIGTERM、SIGINT信号のtrapを使用してクリーンアップハンドラーを登録。
- 大きな一時ファイル作成前に利用可能ディスク容量を検証。
- mktempを使用した安全な一時ディレクトリ作成を使用。

## エラーハンドリングと信号管理

### エラーハンドリング戦略
- **データベース接続エラー**: 指数バックオフでリトライロジックを実装。
- **権限エラー**: 検出して解決のための明確なガイダンスを提供。
- **ディスク容量エラー**: 操作前に利用可能容量をチェックし、優雅に処理。
- **ネットワークタイムアウト**: 適切なデフォルト値での設定可能なタイムアウト値。
- **検証エラー**: すべての入力と設定の早期検証。

### 信号処理実装
- **SIGTERM/SIGINT**: 一時ファイルとデータベース接続のクリーンアップによる優雅なシャットダウン。
- **SIGHUP**: 該当する場合は設定の再読み込み。
- **EXITトラップ**: 終了方法に関係なく常にトリガーされるクリーンアップ。
- **エラートラップ**: コンテキスト付きの予期しないエラーをキャプチャしてログ。

### 復旧機構
- **部分バックアップ復旧**: 中断されたバックアップ操作の継続または再開。
- **接続喪失処理**: 設定可能な制限での自動再接続試行。
- **リソースクリーンアップ**: すべての一時ファイル、接続、ロックが解放されることを保証。

## 依存関係
- Bash 4+
- 標準ツール: pg_dump、mysqldumpなど（setupでインストール）
- 外部ライブラリなし；ポータビリティのための純粋Bash。
