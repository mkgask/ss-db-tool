# SS DB Tool

PostgreSQL、MySQL、MariaDB をサポートするローカル向けデータベースのバックアップ/リストア用 Bash ツール。

注意: 本ツールはα版で、動作確認がまだ十分ではありません。利用は自己責任でお願いします。

## 機能 (サブコマンド)

- **setup**: pg_dump, pg_restore, mysqldump, mysqlのインストール確認とインストール。
- **update**: 上記ツールのアップデート確認とインストール。
- **backup**: pg_dumpまたはmysqldumpを使用してDBバックアップを取得。
- **restore**: pg_restoreまたはmysqlを使用してバックアップを復元。
- **help**: ヘルプメッセージを表示。
- **version**: バージョン情報を表示。

## 管理対象ツール

- **PostgreSQL**: pg_dump, pg_restore
- **MySQL/MariaDB**: mysqldump, mysql
- **圧縮**: gzip, bzip2, xz
- **その他**: timeout

## 使い方

```bash
./ssdb.sh <subcommand> [options]
```

### 例

```bash
# バックアップ
./ssdb.sh backup -h localhost -u user -d mydb -o ./backups

# レストア
./ssdb.sh restore -h localhost -u user -d mydb -f ./backups/backup.sql.gz
```

## オプション

- `-h, --host <host>`: 接続先ホスト名
- `-P, --port <port>`: 接続先ポート番号
- `-u, --user <user>`: 接続ユーザー名
- `-p, --password <password>`: 接続パスワード
- `-d, --database <database>`: 対象データベース名
- `-t, --table <table>`: 対象テーブル名
- `-D, --db-type <type>`: データベースタイプ (pg, mysql, mariadb) [自動検出またはホスト名/ポートから推測]
- `-o, --output-dir <dir>`: 出力ディレクトリ [デフォルト: ./backups]
- `-f, --output-file <file>`: 出力ファイルフォーマット [デフォルト: {timestamp}-{host}-{database}.sql]
- `-c, --compress <type>`: 圧縮タイプ [デフォルト: gzip] (none, gzip, bzip2, xz)
- `-e, --env <file>`: 環境変数ファイル [デフォルト: .env]
- `--timeout <seconds>`: タイムアウト時間（秒） [デフォルト: 10]
- `--dry-run`: 実行せずに確認のみ
- `--help`: ヘルプメッセージを表示
- `-v, --version`: バージョン情報を表示
- `--version-all`: ツールおよび管理対象ツールのバージョン情報を表示（インストール済み現在のバージョンと最新リリースの両方）

## ノート

- apt/yumがないシステムでは、setup/updateはサポートされていないパッケージマネージャーとして報告されます。
- --portのショートオプションは-Pを使用します（-p passwordとの衝突を避けるため）。
- --db-typeのショートオプションは-Dを使用します（-d databaseとの衝突を避けるため）。

### .env 利用可能

#### 許可されたキー
- `HOST, PORT, USER, PASSWORD, DATABASE, TABLE, DB_TYPE, OUTPUT_DIR, OUTPUT_FILE, COMPRESS, TIMEOUT`

#### 優先順位
- 「環境変数 > CLI > .env」

#### 環境変数での指定
- すべて `SSDB_` プレフィックスで上書き可能（例: `SSDB_HOST`, `SSDB_PORT`, `SSDB_PASSWORD` など）。

#### 作成手順
1. `.env.example` を `.env` にコピー。
2. `.env` の値を実環境の接続情報に置き換える。

例:
```bash
cp .env.example .env
sed -i 's/your_db_user/alice/' .env
sed -i 's/your_db_password/superSecret123!/' .env
```

#### 注意事項
- `.env` は `.gitignore` 対象。必要に応じて `chmod 600 .env` を推奨。
- CI では `.env` ではなく環境変数（Secrets）での注入を推奨。

## ライセンス

MIT License
