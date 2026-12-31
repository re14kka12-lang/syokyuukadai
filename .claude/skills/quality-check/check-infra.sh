#!/usr/bin/env bash
# Terraform とスクリプトの検査、公開してはいけない内容の確認。リポジトリの一番上で実行する。
# 外部のツールには、Git で管理しているファイル(と追加予定のファイル)だけを渡し、
# .env や tfstate は見せない
# 関数は run を通して呼ぶため、「呼ばれていない」の指摘は除く
# shellcheck disable=SC2329
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failed=0

run() {
  echo "=== $1"
  shift
  if "$@"; then echo "OK"; else echo "NG"; failed=1; fi
}

# Git Bash では、Windows の形のパスにしてコンテナに渡す
host_path() { if command -v cygpath >/dev/null; then cygpath -w "$1"; else echo "$1"; fi; }
box() { MSYS_NO_PATHCONV=1 docker run --rm "$@"; }

mkdir "$work/src"
git ls-files -z --cached --others --exclude-standard |
  while IFS= read -r -d '' file; do
    [ -f "$file" ] && mkdir -p "$work/src/$(dirname "$file")" && cp "$file" "$work/src/$file"
  done
src=$(host_path "$work/src")

# ---- Terraform
run "terraform fmt" terraform -chdir=infra fmt -check -diff
run "terraform validate" terraform -chdir=infra validate -no-color
run "tflint" box -v "$src/infra:/data:ro" --entrypoint sh ghcr.io/terraform-linters/tflint:v0.66.0 \
  -c 'cp -r /data /tmp/infra && cd /tmp/infra && tflint --init >/dev/null && tflint'
run "checkov" box --network none -v "$src/infra:/data:ro" bridgecrew/checkov:3.4.20 \
  --directory /data --framework terraform --quiet --compact --skip-download

# ---- シェルスクリプト
run "shellcheck" box --network none -v "$src:/data:ro" -w /data koalaman/shellcheck:v0.12.0 \
  ops/aws/remote-deploy.sh infra/user_data.sh ops/backup.sh ops/restore.sh .claude/skills/quality-check/check-infra.sh

# ---- 公開してはいけない内容
forbidden_names() {
  ! git ls-files --cached --others --exclude-standard |
    grep -Ei '(^|/)\.env($|\.)|\.(pem|key|p12|pfx|ppk|tfstate|tfvars|tfplan|sqlite3?|dump|enc)$|\.tfstate\.|\.sql(\.gz)?$|(^|/)(id_rsa|id_ed25519|credentials|rclone\.conf)' |
    grep -vE '(^|/)\.env(\.prod)?\.example$'
}
run "上げてはいけない名前のファイル" forbidden_names

# AWS のアカウント ID やリソースの ID を書いていないか
forbidden_ids() {
  ! grep -rnE '(AKIA|ASIA)[0-9A-Z]{16}|\b(i|vpc|sg|subnet|vol)-[0-9a-f]{17}\b|arn:aws:[a-z0-9-]+:[a-z0-9-]*:[0-9]{12}' "$work/src"
}
run "アクセスキーや AWS の ID" forbidden_ids

git clone -q --mirror . "$work/history" || exit 1
run "gitleaks(コミットの履歴)" box --network none -v "$(host_path "$work/history"):/repo:ro" \
  ghcr.io/gitleaks/gitleaks:v8.30.1 git /repo --redact --no-banner
run "gitleaks(手元のファイル)" box --network none -v "$src:/data:ro" \
  ghcr.io/gitleaks/gitleaks:v8.30.1 dir /data --redact --no-banner

exit $failed
