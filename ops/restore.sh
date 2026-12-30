#!/usr/bin/env bash
# バックアップからデータベースを戻す。今の内容は置き換えられる
set -euo pipefail

file="/backups/${1:?使い方: restore.sh ファイル名}"
openssl enc -d -aes-256-cbc -pbkdf2 -pass env:BACKUP_PASSPHRASE -in "$file" |
  gunzip | mysql -h "$DB_HOST" -u "$DB_USER" "$DB_NAME"
echo "戻しました: $file"
