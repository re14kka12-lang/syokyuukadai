---
name: quality-check
description: この家計簿アプリの品質チェック。テスト、コードチェック、脆弱性の検査、Terraform の検査、公開してはいけない内容の確認を行う。コミットやプルリクエストの前、「品質チェックして」と頼まれたときに使う。
---

# 品質チェック

変更した部分に関係なく、プルリクエストの前にすべて実行する。失敗したら直してから、もう一度実行する。
結果は、実行した項目と成否を分けて報告する。実行できなかった項目は、そう書く。

## 1. アプリ

リポジトリの一番上で実行する。API は `docker compose up -d` で起動してから確かめる。

| 対象 | コマンド |
| --- | --- |
| APIのテスト | `docker compose exec -e RAILS_ENV=test api bin/rspec` |
| APIのコードチェック | `docker compose exec api bin/rubocop` |
| APIの脆弱性の検査 | `docker compose exec api bin/brakeman` と `docker compose exec api bin/bundler-audit check --update` |
| 画面 | `cd frontend && npm run typecheck && npm run lint && npm run format:check && npm test && npm run build` |
| 画面の依存の検査 | `cd frontend && npm audit --audit-level=high` |

## 2. Terraform、スクリプト、公開してはいけない内容

Docker と Terraform が必要。AWS には接続しない。

```sh
bash .claude/skills/quality-check/check-infra.sh
```

| 項目 | ツール | 確かめること |
| --- | --- | --- |
| 書式と文法 | `terraform fmt`、`terraform validate` | 書き方の誤り |
| 静的解析 | tflint（AWS の規則つき） | 存在しない種類の指定、使っていない定義 |
| 安全と設定 | checkov | 公開しすぎ、暗号化の不足、権限の広すぎ |
| シェル | shellcheck | スクリプトの誤り |
| 公開してはいけない内容 | ファイル名と ID の確認、gitleaks | 秘密の値、鍵、tfstate、アカウントやリソースの ID |

初回は、`terraform -chdir=infra init` を先に実行する。

### checkov の指摘への対応

- 無料で直せるものは直す。
- 料金がかかる、または理由があって直さないものは、対象のリソースに `#checkov:skip=ID:理由` を書く。理由のない除外はしない。

## 3. 変更が AWS に与える影響（`infra/` を変えた場合）

AWS の認証が必要。**確認だけで、適用はしない。**

```sh
terraform -chdir=infra plan
```

- `destroy` や `must be replaced` があれば、理由を確かめてから先に進む。RDS の作り直しは記録が消えるため、必ずユーザーに確認する。
- 適用は `ops/aws/kakeibo.ps1 deploy` で行う（README を参照）。

## 4. プルリクエストの前に

- `git status` と `git diff --stat main` で、意図しないファイルがないかを見る。
- `.env`、認証ファイル、鍵、データベースのファイル、`*.tfstate` は上げない。`git add -f` は使わない。
- 資料に、アカウント ID、リソースの ID、IP アドレス（構成を示す私設アドレスを除く）、他のプロジェクトの名前を書かない。
