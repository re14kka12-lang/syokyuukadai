#!/usr/bin/env bash
# データベース全体のバックアップ
#   once   作って、BACKUP_REMOTE があれば外部にもコピーする
#   local  作るだけ(復元の前に使う)
#   copy   外部へのコピーだけ
#   notify 通知メールが届くかを試す
#   daily  毎日 once を行い、失敗したら ALERT_EMAIL に知らせる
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
  local name
  name="kakeibo-$(date +%Y%m%d-%H%M%S)-$$.sql.gz.enc"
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

# 暗号化したファイルだけを、外部の保存先(rclone の指定)にコピーする
copy() {
  [ -n "${BACKUP_REMOTE:-}" ] || return 0
  local only=(--include 'kakeibo-*.sql.gz.enc' --include 'kakeibo-*.sql.gz.enc.sha256')
  rclone copy "$dir" "$BACKUP_REMOTE" "${only[@]}"
  # 外部の古いものを消すのは、コピーできたときだけ
  rclone delete "$BACKUP_REMOTE" --min-age "${BACKUP_KEEP_DAYS:-14}d" "${only[@]}"
  touch "$dir/.last-copy"
  echo "外部にコピーしました: $BACKUP_REMOTE"
}

# ALERT_EMAIL に知らせる。.env.prod の SMTP の設定を使う
send_mail() {
  local subject=$1 body=$2 port=${SMTP_PORT:-587} url options=()
  if [ "$port" = 465 ]; then
    url="smtps://$SMTP_ADDRESS:$port"
  else
    url="smtp://$SMTP_ADDRESS:$port"
    [ "${SMTP_TLS:-required}" = off ] || options+=(--ssl-reqd)
  fi
  [ -z "${SMTP_USER:-}" ] || options+=(--user "$SMTP_USER:${SMTP_PASSWORD:-}")

  printf 'From: %s\nTo: %s\nSubject: =?UTF-8?B?%s?=\nContent-Type: text/plain; charset=UTF-8\nContent-Transfer-Encoding: base64\n\n%s\n' \
    "$MAIL_FROM" "$ALERT_EMAIL" "$(printf '%s' "$subject" | base64 -w0)" "$(printf '%s\n' "$body" | base64)" |
    curl --silent --show-error --max-time 30 --crlf "${options[@]}" "$url" \
      --mail-from "$MAIL_FROM" --mail-rcpt "$ALERT_EMAIL" --upload-file -
}

# 同じ失敗が続いても、通知は1日1回にする
last_notified=0
notify() {
  echo "$1" >&2
  [ -n "${ALERT_EMAIL:-}" ] || return 0
  local now
  now=$(date +%s)
  [ $((now - last_notified)) -ge 86400 ] || return 0
  if send_mail "家計簿アプリ: バックアップの失敗" "$1
サーバーで docker compose logs backup を確認してください。"; then
    last_notified=$now
  else
    echo "通知メールを送れませんでした" >&2
  fi
}

case "${1:-once}" in
  once)
    backup
    copy
    ;;
  local) backup ;;
  copy) copy ;;
  notify)
    [ -n "${ALERT_EMAIL:-}" ] || { echo "ALERT_EMAIL を設定してください" >&2; exit 1; }
    send_mail "家計簿アプリ: 通知のテスト" "バックアップに失敗すると、このアドレスに知らせます。"
    echo "送りました: $ALERT_EMAIL"
    ;;
  daily)
    while true; do
      # 別の bash で実行するので、中の set -e は if の中でも効く
      if ! bash "$0" local; then
        notify "バックアップの作成に失敗しました。1分後にやり直します。"
        sleep 60
        continue
      fi
      # コピーに失敗したら、1時間ごとにコピーだけをやり直す
      for ((hour = 0; hour < 24; hour++)); do
        if bash "$0" copy; then
          last_notified=0
          sleep $(((24 - hour) * 3600))
          break
        fi
        notify "外部の保存先へのコピーに失敗しました。サーバー内のバックアップはできています。"
        sleep 3600
      done
    done
    ;;
  *) echo "使い方: backup.sh [once|local|copy|notify|daily]" >&2; exit 1 ;;
esac
