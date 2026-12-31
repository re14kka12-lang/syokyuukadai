#!/usr/bin/env bash
# EC2 の中で動く配置の処理。ops/aws/kakeibo.ps1 の deploy が SSM から呼ぶ(root で実行する)
#   remote-deploy.sh リージョン
# 何度実行しても同じ結果になる
set -euo pipefail
umask 077

export AWS_DEFAULT_REGION=${1:?使い方: remote-deploy.sh リージョン}
# SSM から実行すると HOME がない
export HOME=${HOME:-/root}
app=/opt/kakeibo
log=/var/log/kakeibo-deploy.log
cd "$app"

param() { aws ssm get-parameter --name "/kakeibo/$1" --with-decryption --query Parameter.Value --output text; }

DB_HOST=$(param db-host)
DB_PASSWORD=$(param db-password)
SECRET_KEY_BASE=$(param secret-key-base)
ADMIN_PASSWORD=$(param db-admin-password)

# コンテナに渡す値。root だけが読める
cat >.env.aws <<EOF
DB_HOST=$DB_HOST
DB_PASSWORD=$DB_PASSWORD
SECRET_KEY_BASE=$SECRET_KEY_BASE
EOF

compose=(docker compose -f compose.aws.yaml --env-file .env.aws)

echo "イメージを組み立てます(初回は10分ほどかかります)"
"${compose[@]}" build >"$log" 2>&1 || { tail -n 60 "$log" >&2; exit 1; }

# アプリ用の利用者を作る。このデータベースだけを使える。管理者のパスワードは、この作業の間だけ渡す
export ADMIN_PASSWORD
"${compose[@]}" run --rm -T --no-deps -e ADMIN_PASSWORD api ruby - <<'RUBY'
require "bundler/setup"
require "mysql2"

admin = Mysql2::Client.new(
  host: ENV.fetch("DB_HOST"), username: "admin", password: ENV.fetch("ADMIN_PASSWORD"),
  ssl_mode: ENV.fetch("DB_SSL_MODE").to_sym, sslca: ENV.fetch("DB_SSL_CA")
)
user = "'kakeibo'@'%'"
password = admin.escape(ENV.fetch("DB_PASSWORD"))
admin.query("CREATE USER IF NOT EXISTS #{user} IDENTIFIED BY '#{password}'")
admin.query("ALTER USER #{user} IDENTIFIED BY '#{password}'")
admin.query("GRANT ALL PRIVILEGES ON `kakeibo\\_production`.* TO #{user}")
puts "データベースの利用者を用意しました"
RUBY
unset ADMIN_PASSWORD

"${compose[@]}" up -d --wait >>"$log" 2>&1 || { tail -n 60 "$log" >&2; "${compose[@]}" logs --tail 40 >&2; exit 1; }

# 組み立ての途中のものを消して、ディスクを空ける
docker image prune -f >>"$log" 2>&1

"${compose[@]}" ps --format '{{.Service}}: {{.Status}}'
echo "配置しました: $(git log -1 --format='%h %s')"
