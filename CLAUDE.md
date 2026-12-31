# 家計簿アプリ

収入と支出を記録し、月ごとの収支を確認する個人向けの家計簿アプリ。

- 要件定義書：[docs/要件定義書.md](docs/要件定義書.md)
- 画面設計書：[docs/画面設計書.md](docs/画面設計書.md)
- データ設計書：[docs/データ設計書.md](docs/データ設計書.md)
- 技術選定書：[docs/技術選定書.md](docs/技術選定書.md)
- インフラ構成書：[docs/インフラ構成書.md](docs/インフラ構成書.md)

## GitHubの開発ルール

### ブランチ

- `main` は常に動く状態にし、直接コミットしない。
- ブランチ名は次の形にする。
  - `feature/機能名`：機能の追加
  - `fix/内容`：不具合の修正
  - `docs/内容`：資料の追加・変更

### 作業の流れ

1. Issueを作る。
2. `main` からブランチを切る。
3. コミットする。
4. プルリクエストを作る。
5. 内容を確認してマージする。
6. 使い終わったブランチを削除する。

### コミット

- メッセージは `種類: 内容` の形にする（例：`feat: 収支の登録画面を追加`）。
- 種類は次から選ぶ。
  - `feat`：機能
  - `fix`：修正
  - `docs`：資料
  - `style`：見た目
  - `refactor`：コードの整理
  - `chore`：設定など
- 1つのコミットには1つの変更だけを入れる。

### 禁止事項

- パスワードやAPIキーをコミットしない（このリポジトリは公開されている）。
- `.env`、認証ファイル、SSH秘密鍵、データベースのファイルやバックアップ、Terraformの管理情報（`*.tfstate`、`*.tfvars`）は、GitやGitHubに上げない。共有もしない（チャット、Issue、プルリクエスト、ログへの貼り付けを含む）。
- `git add -f` で、除外しているファイルを追加しない。
- `git push --force` を使わない。

## 開発で使うコマンド

| 目的 | コマンド |
| --- | --- |
| MySQLとAPIの起動 | `docker compose up -d` |
| 画面の起動 | `cd frontend && npm run dev` |
| APIのテスト | `docker compose exec -e RAILS_ENV=test api bin/rspec` |
| APIのコードチェック | `docker compose exec api bin/rubocop` |
| APIの脆弱性の検査 | `docker compose exec api bin/brakeman && docker compose exec api bin/bundler-audit check --update` |
| 画面の型チェック | `cd frontend && npm run typecheck` |
| 画面のコードチェック | `cd frontend && npm run lint && npm run format:check` |
| 画面のテスト | `cd frontend && npm test` |
| Terraformと秘密情報の検査 | `bash .claude/skills/quality-check/check-infra.sh` |

プルリクエストの前に、品質チェックのスキル（`.claude/skills/quality-check/SKILL.md`）を実行する。

## AWSの運用ルール

- AWSは管理コンソールで変更せず、`infra/` の Terraform と AWS CLI で操作する。
- 操作は `powershell -ExecutionPolicy Bypass -File ops\aws\kakeibo.ps1 <deploy|start|connect|stop|status|destroy>` を使う（詳しくは README）。
- 起動や配置をしたら、確認が終わり次第すぐ `stop` し、`status` で両方が `stopped` か確かめる。作業を中断するときも停止する。
- 削除（`destroy`、`terraform destroy`）は、必ず事前にユーザーの確認を取る。
- 無料の範囲を超える構成（NAT Gateway、Elastic IP、ロードバランサー、Multi-AZ、大きい種類への変更など）は、追加する前に確認を取る。
- 同じアカウントにある、このアプリ以外のリソース（`Project = kakeibo` のタグがないもの）は触らない。
