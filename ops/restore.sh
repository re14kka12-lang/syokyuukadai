#!/usr/bin/env bash
# バックアップからデータベースを戻す。今の内容は置き換えられる
# 中身を確かめてから始め、途中で失敗したら、戻す前の状態にする
set -euo pipefail
umask 077

name=${1:?使い方: restore.sh ファイル名}
file="/backups/$name"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mysql_db() { mysql -h "$DB_HOST" -u "$DB_USER" "$DB_NAME" "$@"; }

# 暗号化されたファイルを、平文の SQL にする。壊れていれば失敗する
unpack() {
  openssl enc -d -aes-256-cbc -pbkdf2 -pass env:BACKUP_PASSPHRASE -in "$1" | gunzip >"$2"
  [ "$(grep -c '^-- Dump completed' "$2")" -eq 2 ]
}

# 今あるテーブルをすべて消してから読み込む
load() {
  local drops
  drops=$(mysql_db -N -e "SELECT CONCAT('DROP TABLE IF EXISTS \`', table_name, '\`;') FROM information_schema.tables WHERE table_schema = DATABASE()")
  { echo "SET FOREIGN_KEY_CHECKS=0;"; echo "$drops"; cat "$1"; } | mysql_db
}

[ -f "$file" ] || { echo "ファイルがありません: $file" >&2; exit 1; }
if [ -f "$file.sha256" ]; then
  (cd /backups && sha256sum --quiet -c "$name.sha256") || { echo "ファイルが壊れています。何も変更していません" >&2; exit 1; }
fi
unpack "$file" "$work/target.sql" 2>/dev/null ||
  { echo "ファイルを読み取れないか、内容が不完全です。何も変更していません" >&2; exit 1; }

# 戻す前の状態を保存する。これに失敗したら何も変更しない
before=$(bash /ops/backup.sh local | sed -n 's/^作成しました: //p')
unpack "$before" "$work/before.sql"
echo "戻す前の状態を保存しました: $before"

set +e
load "$work/target.sql"
status=$?
set -e
if [ "$status" -ne 0 ]; then
  echo "戻せませんでした。戻す前の状態にします" >&2
  load "$work/before.sql"
  exit 1
fi
echo "戻しました: $file"
