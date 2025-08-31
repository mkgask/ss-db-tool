# SS DB Tool の要求仕様

## 概要
PostgreSQL、MySQL、MariaDBに対応したローカルDBバックアップ/レストアツールのBashスクリプト。

## 対応データベース
- PostgreSQL
- MySQL
- MariaDB

## 必要なツール
- PostgreSQL: pg_dump, pg_restore
- MySQL/MariaDB: mysqldump, mysql
- 圧縮: gzip, bzip2, xz (--compressオプション用)
- その他: timeout (--timeoutオプション用)

## サブコマンド
- setup: pg_dump, pg_restore, mysqldump, mysqlが存在しない場合チェックしてインストール（バージョンアップは行わない）。
- update: インストール済みのpg_dump, pg_restore, mysqldump, mysqlをチェックしてアップグレード（新規インストールは行わない）。
- backup: pg_dumpまたはmysqldumpを使用してバックアップを取得。
- restore: pg_restoreまたはmysqlを使用してバックアップを復元。
- help: ヘルプメッセージを表示。
- version: ツール本体のバージョンのみを表示。

## オプション
- -h/--host: 接続先ホスト名
- -P/--port: 接続先ポート番号
- -u/--user: 接続ユーザー名
- -p/--password: 接続パスワード（安全に扱い、平文を避ける）
- -d/--database: 対象データベース名
- -t/--table: 対象テーブル名
- -D/--db-type: データベースタイプ (pg, mysql, mariadb) [指定されない場合は自動検出またはホスト名/ポートから推測]
- -o/--output-dir: 出力ディレクトリ（デフォルト: ./backups）
- -f/--output-file: 出力ファイルフォーマット（デフォルト: {timestamp}-{host}-{database}.sql）
- -c/--compress: 圧縮タイプ（デフォルト: gzip; オプション: none, gzip, bzip2, xz）
- -e/--env: 環境変数ファイル（デフォルト: .env）
- --timeout: タイムアウト時間（秒）（デフォルト: 10）
- --dry-run: ドライラン
- --help: ヘルプ
- -v/--version: ツール本体のバージョンのみ
- --version-all: ツールおよび管理対象ツールのバージョン（インストール済み現在のバージョンと最新リリースの両方）

## 使い方の例
- バックアップ: `./ssdb.sh backup -h localhost -u user -d mydb -o ./backups`
- レストア: `./ssdb.sh restore -h localhost -u user -d mydb -f backup.sql`

## 重要な懸念事項
- セキュリティ: パスワードは `.env`・環境変数・CLI から取り扱い可能。機密情報をログに出力しない。
- エラーハンドリング: タイムアウトと優雅な失敗を実装。
- テスタビリティ: 関数を純粋にし、依存を注入可能にする。
- 関心事の分離: DB操作、ファイル処理、ログを分離。

## 設定ファイル（.env）
- `.env` から読み込まれる許可キー:
	- `HOST, PORT, USER, PASSWORD, DATABASE, TABLE, DB_TYPE, OUTPUT_DIR, OUTPUT_FILE, COMPRESS, TIMEOUT`
- 優先順位: 「環境変数 > CLI > .env」。CI 等では `SSDB_PASSWORD` などの環境変数で上書き可能。
- リポジトリの `.gitignore` に `.env` は含まれています。必要に応じてファイル権限を 600 に設定してください。

### .env の作成手順
1. `.env.example` を `.env` にコピーします。
2. `.env` のサンプル値を実環境の接続情報に置き換えます。
