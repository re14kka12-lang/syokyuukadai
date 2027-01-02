# 家計簿アプリ

日々の収入と支出を記録し、月ごとのお金の使い方をひと目で確認できるWebアプリです。

## このアプリでできること

「何にいくら使ったか分からない」を解消し、支出の見直しを助けます。

| 機能 | 内容 |
| --- | --- |
| 収支の記録 | 日付、金額、カテゴリ、メモを登録できます。後から修正や削除もできます |
| カレンダー | 日ごとの収入と支出を確認し、日付を選ぶと何に使ったかが分かります |
| 色分け | カテゴリごとの色で見分けられます。色は変更できます |
| 期間の切り替え | 1ヶ月、半年、1年、全期間で収支を確認できます |
| 口座の管理 | 口座ごとの残高、入出金、引き落とし予定を確認できます。パスコードで保護します |
| 現在の残高 | 今の残高を設定すると、記録に合わせて増減します。普段はモザイクで隠れます |
| 明細の一覧 | 月ごとの記録を、日付の新しい順で確認できます |
| 月の集計 | 収入の合計、支出の合計、収支（収入−支出）を表示します |
| 支出の内訳 | カテゴリ別の割合を円グラフで表示します |
| カテゴリの管理 | カテゴリを追加したり、名前を変えたりできます |
| 絞り込み | カテゴリやメモの言葉で、記録を探せます |

## 画面

| 画面 | できること |
| --- | --- |
| ホーム | 現在の残高、月の収支、支出の内訳を確認する |
| カレンダー | 日ごとの収支と内訳を確認する |
| 登録・編集 | 収支を登録、修正、削除する |
| 一覧 | 月ごとの明細を確認する |
| カテゴリ設定 | カテゴリを追加し、名前と色を変更する |
| 口座 | 口座ごとの残高と入出金を管理する（パスコードが必要） |
| 設定 | パスワード、パスコードの変更、バックアップ、ログアウト、退会 |

## ご利用にあたって

- 個人利用を想定しています。画面を開ける人は、誰でもアカウントを作れます。
- ユーザーネームとパスワードでログインします。メールアドレスは使いません。利用者ごとに記録は分かれ、ほかの利用者の記録は見えません。
- 「設定」から退会すると、アカウントと記録を削除します。バックアップに残る分は14日で消えます。
- パスワードを忘れた場合は、登録時に表示される復旧コードで再設定します。パスワードと復旧コードの両方を失くすと、記録を開けません。
- 口座画面はパスコードでも保護します。忘れた場合は「設定」でログインのパスワードを使って再設定します。
- 「設定」から、自分の記録をファイルに書き出し、元に戻せます。ファイルは暗号化されません。
- データベースは暗号化していません。サーバーを管理する人は、記録を読めます。

次の機能は含まれません。

- メールアドレスの登録と、メールでのパスワード再設定（復旧コードを使います）
- 家族との共有、銀行やクレジットカードとの連携、レシートの読み取り
- 予算の設定、CSV出力、定期支出の自動登録

## 動作環境

Chrome、Safari、Edgeの最新版を対象にします。画面の確認はEdgeで行っていて、ChromeとSafariは未確認です。

## セットアップ方法（開発用）

Docker Desktop、Node.js 26、Gitが必要です。

1. リポジトリを取得する。
   ```sh
   git clone https://github.com/re14kka12-lang/syokyuukadai.git
   cd syokyuukadai
   ```
2. `.env.example` を `.env` という名前でコピーし、パスワードを設定する。
3. Docker Desktopを起動し、データベースとAPIを起動する。
   ```sh
   docker compose up -d --build
   ```
4. 画面を起動する。
   ```sh
   cd frontend
   npm install
   npm run dev
   ```
5. ブラウザで http://127.0.0.1:3000 を開き、アカウントを作る。ユーザーネームは3〜30文字で、文字、数字、`_`、`-` が使える。表示される復旧コードは、必ず控える。

終了するときは、画面を `Ctrl+C` で止めて、`docker compose down` を実行します。記録は残ります。

### 以前の版の記録を引き継ぐ（該当する場合のみ）

ログイン機能を追加する前の版から使っている場合は、画面でアカウントを作ったあと、次を実行します。

```sh
docker compose exec -e USER_NAME=自分のユーザーネーム api bin/rails users:claim_legacy
```

## コードの確認

プルリクエストと `main` への反映で、GitHub Actions が次のチェックを実行します。手元でも同じ確認ができます。

```sh
docker compose exec -e RAILS_ENV=test api bin/rspec
docker compose exec api bin/rubocop
docker compose exec api bin/brakeman
docker compose exec api bin/bundler-audit check --update
cd frontend
npm run lint && npm run format:check && npm run typecheck && npm test
```

## 本番環境で動かす

Dockerが使えるサーバーと、そのサーバーを指すドメイン名が必要です。80番と443番のポートを開けます。バックアップの失敗をメールで知らせる場合は、SMTP サーバー（メール配信サービス）も必要です。

1. `.env.prod.example` を `.env.prod` という名前でコピーし、値を設定する。
2. 起動する。HTTPSの証明書は自動で取得します。
   ```sh
   docker compose -f compose.prod.yaml --env-file .env.prod up -d --build
   ```

### 利用者の管理

公開すると、URLを知っている人は誰でもアカウントを作れます。起動したら自分のアカウントを作り、ときどき利用者の一覧を確認してください。記録は利用者ごとに分かれているため、ほかの人に自分の記録は見えません。

```sh
# 登録されているユーザーネームを表示する
docker compose -f compose.prod.yaml --env-file .env.prod exec api bin/rails users:list
# 利用者を削除する（記録もすべて消える）
docker compose -f compose.prod.yaml --env-file .env.prod exec -e USER_NAME=削除する名前 api bin/rails users:remove
```

### バックアップと復元

`backups/` に、暗号化したバックアップを1日1回作り、14日分を残します。`BACKUP_PASSPHRASE` を失くすと戻せないため、サーバーとは別の場所にも保管してください。

```sh
# すぐに作る
docker compose -f compose.prod.yaml --env-file .env.prod exec backup bash /ops/backup.sh once
# 戻す（今の内容は置き換わり、全員がログインし直しになる）
docker compose -f compose.prod.yaml --env-file .env.prod stop web api
docker compose -f compose.prod.yaml --env-file .env.prod exec backup bash /ops/restore.sh ファイル名
docker compose -f compose.prod.yaml --env-file .env.prod start api web
```

復元は、ファイルを確かめてから始め、直前の状態を `backups/` に保存します。途中で失敗したら、直前の状態に戻します。バックアップより後に退会した人の記録は復元されるため、削除し直してください。

#### 外部への保存

サーバーの故障に備え、[rclone](https://rclone.org/) で Google Drive や S3 などにもコピーできます。送るのは暗号化したファイルだけです。

1. 保存先を登録する。画面の質問に答え、保存先に名前（例：`remote`）を付けます。設定は `rclone/` に保存します（認証情報を含むため、GitHubに上げません）。
   ```sh
   docker compose -f compose.prod.yaml --env-file .env.prod run --rm --no-deps --entrypoint rclone backup config
   ```
2. `.env.prod` の `BACKUP_REMOTE` に `remote:kakeibo` のように設定し、起動し直す。
3. コピーできるか確かめる。
   ```sh
   docker compose -f compose.prod.yaml --env-file .env.prod up -d --build backup
   docker compose -f compose.prod.yaml --env-file .env.prod exec backup bash /ops/backup.sh once
   ```

外部でも14日を過ぎたファイルは削除します。サーバーを作り直した場合は、次のコマンドで取り戻してから復元します。

```sh
docker compose -f compose.prod.yaml --env-file .env.prod exec backup bash -c 'rclone copy "$BACKUP_REMOTE" /backups'
```

#### 失敗の通知

`.env.prod` の `ALERT_EMAIL` とメールサーバー（`SMTP_ADDRESS` など）を設定すると、バックアップの作成や外部へのコピーに失敗したときにメールで知らせます（1日1回まで）。届くかは、次のコマンドで確かめます。

```sh
docker compose -f compose.prod.yaml --env-file .env.prod exec backup bash /ops/backup.sh notify
```

サーバーやバックアップの仕組み自体が止まると、通知は届きません。26時間以内に成功していないと、`docker compose ps` で `backup` が `unhealthy` になるので、ときどき確認してください。

## ディレクトリ構成

| 場所 | 内容 |
| --- | --- |
| `frontend/` | 画面（Next.js） |
| `backend/` | API（Ruby on Rails） |
| `infra/` | AWSの構成（Terraform） |
| `ops/` | 配置、起動と停止、バックアップのスクリプト |
| `docs/` | 設計資料 |
| `compose*.yaml` | 開発用、自分のサーバー用、AWS用の構成 |

## AWSで動かす（EC2とRDS）

構成図と設定の方針は[インフラ構成書](docs/インフラ構成書.md)を参照してください。

管理コンソールを使わず、Terraform と AWS CLI で作ります。画面とAPIは公開せず、このPCからだけ使います。EC2の受信ポートは1つも開けません。このPCのAWS認証情報を持つ人だけが接続できます。

```
このPC ── SSMのポート転送 ──> EC2（画面：3000番、API：3001番）── TLS ──> RDS（MySQL）
```

必要なものは、AWSアカウント（CLIで認証済み）、AWS CLI、[Session Manager プラグイン](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html)、Terraform 1.11以上です。リポジトリの一番上で実行します。

```powershell
# 作成して配置する（初回は20分ほど）。配置するのは、GitHubに送ってある main の内容
powershell -ExecutionPolicy Bypass -File ops\aws\kakeibo.ps1 deploy
# このPCで使えるようにする。画面は http://localhost:8080、APIは http://localhost:3001（使っている間は閉じない）
powershell -ExecutionPolicy Bypass -File ops\aws\kakeibo.ps1 connect
# 使い終わったら必ず停止する
powershell -ExecutionPolicy Bypass -File ops\aws\kakeibo.ps1 stop
```

開発用のAPIが3001番を使っている場合は、`connect -ApiPort 3101` のように別の番号を指定します。

2回目からは、`start` で起動して `connect` で開きます。状態は `status` で確認できます。プログラムを更新したときは、`deploy` をもう一度実行します。

サーバーの中を調べるときは、起動してから `ssh` を使います。`ssh -Run 'コマンド'` で1つのコマンドも実行できます。22番ポートは開けず、SSM の中を通します。鍵はこのPCの `~/.ssh/kakeibo_ed25519` に作り、公開鍵は接続のたびに60秒だけ有効になります。

### 料金

AWSの[無料プラン](https://aws.amazon.com/free/)での利用を想定しています。無料プランの間は請求されず、次の分がクレジットから引かれます（東京リージョンの概算）。

| 状態 | 消費するクレジット |
| --- | --- |
| 起動中 | 約 $0.06／時 |
| 停止中 | 約 $4〜5／月（ディスクの分。停止しても0にはなりません） |

クレジットを使い切るか、無料プランの期限が来ると、アカウントは使えなくなります。有料プランに切り替えると請求が始まります。

止め忘れに備えて、次の2つを設定しています。

- EC2を起動してから2時間後に、RDSとEC2を停止する。
- 毎日3時（日本時間）に停止する。停止したRDSは7日後にAWSが自動で起動するため、止め直します。

### 記録とバックアップ

- AWS側の記録は、空の状態から始まります。手元の記録は、設定画面の「バックアップ」で書き出して取り込めます。
- バックアップはRDSの自動バックアップ（1日分）です。停止している間は作られません。長く残したい場合は、設定画面で書き出してください。

### 削除

```powershell
powershell -ExecutionPolicy Bypass -File ops\aws\kakeibo.ps1 destroy
```

`delete` と入力すると、作ったものをすべて削除します。記録と自動バックアップも消えます。もう一度使うときは `deploy` を実行します（記録は空の状態になります）。最後のスナップショットを残すかは、途中で選べます（残すとクレジットを消費します）。

Terraform の管理情報（`infra/terraform.tfstate`）は、このPCだけに保存します。失くすと Terraform で削除できなくなるため、削除するまで消さないでください。

プルリクエストの前の確認は、品質チェックのスキル（`.claude/skills/quality-check/`）にまとめています。Terraform などの検査は `bash .claude/skills/quality-check/check-infra.sh` で実行します。

## 使用している技術

| 区分 | 技術 |
| --- | --- |
| フロントエンド | TypeScript、Next.js |
| バックエンド | Ruby、Ruby on Rails |
| データベース | MySQL |
| AWSへの配置 | Terraform、AWS CLI、EC2、RDS |

バージョンは[技術選定書](docs/技術選定書.md)を参照してください。

## 設計資料

- [要件定義書](docs/要件定義書.md)
- [画面設計書](docs/画面設計書.md)
- [データ設計書](docs/データ設計書.md)
- [技術選定書](docs/技術選定書.md)
- [インフラ構成書](docs/インフラ構成書.md)

## 操作説明の動画

- [操作を録画した動画](videos/demo.mp4)（約8分、音声なし）。登録、カレンダー、一覧、カテゴリ、口座などの操作を確認できます。
