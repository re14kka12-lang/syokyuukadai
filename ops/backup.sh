#!/usr/bin/env bash
# データベース全体のバックアップ。backup.sh once は1回だけ、daily は毎日作る
# 失敗したら、不完全なファイルを残さず、0 以外で終了する
set -euo pipefail
umask 077

dir=/backups

dump() {
  # ログインの状態(sessions の中身)は含めない
  mysqldump --single-transaction --no-tablespaces --skip-masking-policies --set-gtid-purged=OFF \
    --ignore-table="$DB_NAME.sessions" -h "$DB_HOST" -u "$DB_USER" "$DB_NAME"
  mysqldump --no-data --no-tablespaces --skip-masking-policies --set-gtid-purged=OFF \
    -h "$DB_HOST" -u "$DB_USER" "$DB_NAME" sessions
}

# 復号して展開でき、2つの書き出しが最後まで終わっていることを確かめる
verify() {
  local completed
  completed=$(openssl enc -d -aes-256-cbc -pbkdf2 -pass env:BACKUP_PASSPHRASE -in "$1" |
    gunzip | grep -c '^-- Dump completed') || return 1
  [ "$completed" -eq 2 ]
}

backup() {
  local name="kakeibo-$(date +%Y%m%d-%H%M%S)-$$.sql.gz.enc"
  # trap は関数を抜けた後にも動くため、local にしない
  part="$dir/$name.part"
  trap 'rm -f "$part"' EXIT

  dump | gzip | openssl enc -aes-256-cbc -pbkdf2 -salt -pass env:BACKUP_PASSPHRASE -out "$part"
  verify "$part"
  mv "$part" "$dir/$name"
  (cd "$dir" && sha256sum "$name" >"$name.sha256")
  echo "作成しました: $dir/$name"

  # 古いものを消すのは、新しいバックアップができたときだけ
  find "$dir" -name 'kakeibo-*.sql.gz.enc*' -mtime "+${BACKUP_KEEP_DAYS:-14}" -delete
}

case "${1:-once}" in
  once) backup ;;
  daily)
    while true; do
      # if や || の中では set -e が効かないため、別の bash で実行して結果を見る
      set +e
      bash "$0" once
      status=$?
      set -e
      if [ "$status" -eq 0 ]; then
        sleep 86400
      else
        echo "バックアップに失敗しました。1分後にやり直します" >&2
        sleep 60
      fi
    done
    ;;
  *) echo "使い方: backup.sh [once|daily]" >&2; exit 1 ;;
esac
