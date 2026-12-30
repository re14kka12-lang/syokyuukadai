#!/usr/bin/env bash
# データベース全体のバックアップ。backup.sh once は1回だけ、daily は毎日作る
set -euo pipefail
umask 077

backup() {
  local file="/backups/kakeibo-$(date +%Y%m%d-%H%M%S).sql.gz.enc"
  # ログインの状態(sessions の中身)は含めない
  {
    mysqldump --single-transaction --no-tablespaces --skip-masking-policies --set-gtid-purged=OFF \
      --ignore-table="$DB_NAME.sessions" -h "$DB_HOST" -u "$DB_USER" "$DB_NAME"
    mysqldump --no-data --no-tablespaces --skip-masking-policies --set-gtid-purged=OFF -h "$DB_HOST" -u "$DB_USER" "$DB_NAME" sessions
  } | gzip | openssl enc -aes-256-cbc -pbkdf2 -salt -pass env:BACKUP_PASSPHRASE -out "$file.part"
  mv "$file.part" "$file"
  echo "作成しました: $file"
  find /backups -name 'kakeibo-*.sql.gz.enc' -mtime "+${BACKUP_KEEP_DAYS:-14}" -delete
}

case "${1:-once}" in
  once) backup ;;
  daily)
    # 起動直後はテーブルがまだないことがあるため、失敗したら少し待ってやり直す
    while true; do
      if backup; then sleep 86400; else echo "失敗しました。1分後にやり直します" >&2; sleep 60; fi
    done
    ;;
  *) echo "使い方: backup.sh [once|daily]" >&2; exit 1 ;;
esac
