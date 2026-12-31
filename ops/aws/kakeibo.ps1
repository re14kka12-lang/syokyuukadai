# AWS で動かす家計簿アプリの操作(Windows PowerShell 用)
#   .\ops\aws\kakeibo.ps1 deploy [-Ref ブランチ名]   作成・更新して配置する
#   .\ops\aws\kakeibo.ps1 start     起動する(2時間後に自動で停止する)
#   .\ops\aws\kakeibo.ps1 connect   このPCの http://localhost:8080(画面)と http://localhost:3001(API)で使えるようにする
#   .\ops\aws\kakeibo.ps1 stop      停止する(使い終わったら必ず行う)
#   .\ops\aws\kakeibo.ps1 status    状態を表示する
#   .\ops\aws\kakeibo.ps1 ssh [-Run コマンド]  EC2 に SSH で入る(22番ポートは開けない)
#   .\ops\aws\kakeibo.ps1 destroy   すべて削除する(記録も消える)
param(
  [Parameter(Mandatory = $true, Position = 0)]
  [ValidateSet('deploy', 'start', 'stop', 'status', 'connect', 'ssh', 'destroy')]
  [string]$Command,

  # EC2 に配置するブランチやタグ(GitHub に送ってあるもの)
  [ValidatePattern('^[A-Za-z0-9._/-]+$')]
  [string]$Ref = 'main',

  [int]$LocalPort = 8080,
  [int]$ApiPort = 3001,

  # ssh で実行するコマンド(指定がなければ、対話で入る)
  [string]$Run
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$env:PYTHONUTF8 = '1'
$env:AWS_CLI_OUTPUT_ENCODING = 'utf-8'
$env:AWS_PAGER = ''

$infra = Join-Path $PSScriptRoot '..\..\infra'
$repository = 'https://github.com/re14kka12-lang/syokyuukadai.git'

# aws と terraform は、失敗しても例外にならないので、終了コードを確かめる
function Invoke-Aws {
  & aws @args
  if ($LASTEXITCODE -ne 0) { throw "aws $($args[0]) $($args[1]) が失敗しました" }
}

function Invoke-Terraform {
  & terraform "-chdir=$infra" @args
  if ($LASTEXITCODE -ne 0) { throw "terraform $($args[0]) が失敗しました" }
}

# 作成済みなら、その情報を返す。まだなら $null
function Get-Stack {
  $json = (Invoke-Terraform output -json) -join "`n" | ConvertFrom-Json
  if (-not $json.instance_id) { return $null }
  $env:AWS_DEFAULT_REGION = $json.region.value
  return [pscustomobject]@{
    Region   = $json.region.value
    Instance = $json.instance_id.value
    Database = $json.db_identifier.value
  }
}

function Get-RequiredStack {
  $stack = Get-Stack
  if (-not $stack) { throw '作成されていません。先に deploy を実行してください' }
  return $stack
}

function Get-DatabaseState($stack) {
  Invoke-Aws rds describe-db-instances --db-instance-identifier $stack.Database --query 'DBInstances[0].DBInstanceStatus' --output text
}

function Get-ServerState($stack) {
  Invoke-Aws ec2 describe-instances --instance-ids $stack.Instance --query 'Reservations[0].Instances[0].State.Name' --output text
}

# RDS が指定の状態になるまで待つ(最長30分)
function Wait-Database($stack, [string[]]$states) {
  for ($i = 0; $i -lt 120; $i++) {
    $state = Get-DatabaseState $stack
    if ($states -contains $state) { return $state }
    Start-Sleep -Seconds 15
  }
  throw "RDS が $($states -join ' か ') になりません。今の状態: $state"
}

function Start-Stack($stack) {
  # 停止や準備の途中は、終わるまで待ってから起動する
  if ((Wait-Database $stack 'available', 'stopped') -eq 'stopped') {
    Write-Host 'RDS を起動します(数分かかります)'
    Invoke-Aws rds start-db-instance --db-instance-identifier $stack.Database --query 'DBInstance.DBInstanceStatus' --output text | Out-Null
    Wait-Database $stack 'available' | Out-Null
  }
  if ((Get-ServerState $stack) -eq 'stopping') { Invoke-Aws ec2 wait instance-stopped --instance-ids $stack.Instance }
  if ((Get-ServerState $stack) -eq 'stopped') {
    Write-Host 'EC2 を起動します'
    Invoke-Aws ec2 start-instances --instance-ids $stack.Instance --output text | Out-Null
  }
  Invoke-Aws ec2 wait instance-running --instance-ids $stack.Instance
  Wait-Agent $stack
}

# SSM で操作できるようになるまで待つ
function Wait-Agent($stack) {
  for ($i = 0; $i -lt 60; $i++) {
    $ping = Invoke-Aws ssm describe-instance-information --filters "Key=InstanceIds,Values=$($stack.Instance)" --query 'InstanceInformationList[0].PingStatus' --output text
    if ($ping -eq 'Online') { return }
    Start-Sleep -Seconds 10
  }
  throw 'EC2 に SSM で接続できません'
}

# EC2 の中でコマンドを実行し、終わるまで待って結果を表示する
function Invoke-Remote($stack, [string[]]$commands) {
  $request = @{
    DocumentName = 'AWS-RunShellScript'
    InstanceIds  = @($stack.Instance)
    Parameters   = @{ commands = $commands; executionTimeout = @('3600') }
  } | ConvertTo-Json -Depth 4
  $file = [System.IO.Path]::GetTempFileName()
  try {
    [System.IO.File]::WriteAllText($file, $request, (New-Object System.Text.UTF8Encoding $false))
    $id = Invoke-Aws ssm send-command --cli-input-json "file://$file" --query 'Command.CommandId' --output text
  }
  finally { Remove-Item $file -Force }

  do {
    Start-Sleep -Seconds 10
    $status = Invoke-Aws ssm list-command-invocations --command-id $id --query 'CommandInvocations[0].Status' --output text
  } while (@('None', 'Pending', 'InProgress', 'Delayed') -contains $status)

  $result = (Invoke-Aws ssm get-command-invocation --command-id $id --instance-id $stack.Instance --output json) -join "`n" | ConvertFrom-Json
  Write-Host $result.StandardOutputContent
  if ($status -ne 'Success') {
    Write-Host $result.StandardErrorContent
    throw "EC2 での実行が失敗しました($status)"
  }
}

function Stop-Stack($stack) {
  $server = Get-ServerState $stack
  if ($server -ne 'stopped') {
    Write-Host 'EC2 を停止します'
    if ($server -eq 'pending') { Invoke-Aws ec2 wait instance-running --instance-ids $stack.Instance }
    Invoke-Aws ec2 stop-instances --instance-ids $stack.Instance --output text | Out-Null
    Invoke-Aws ec2 wait instance-stopped --instance-ids $stack.Instance
  }
  # 作成直後のバックアップや起動の途中は、停止できないので待つ
  if ((Wait-Database $stack 'available', 'stopped', 'stopping') -eq 'available') {
    Write-Host 'RDS を停止します(数分かかります)'
    Invoke-Aws rds stop-db-instance --db-instance-identifier $stack.Database --query 'DBInstance.DBInstanceStatus' --output text | Out-Null
  }
  Wait-Database $stack 'stopped' | Out-Null
  Show-Status $stack
}

function Show-Status($stack) {
  Write-Host "EC2: $(Get-ServerState $stack)"
  Write-Host "RDS: $(Get-DatabaseState $stack)"
}

switch ($Command) {
  'deploy' {
    Invoke-Terraform init -input=false | Out-Null
    $stack = Get-Stack
    # 停止中の RDS は変更できないので、先に起動する
    if ($stack) { Start-Stack $stack }

    Invoke-Terraform apply -input=false -auto-approve
    $stack = Get-RequiredStack
    Write-Host '配置します'
    Wait-Database $stack 'available' | Out-Null
    Wait-Agent $stack
    Invoke-Remote $stack @(
      'set -eu',
      # 最初の起動の準備(Docker の導入など)が終わるのを待つ
      'export HOME=/root',
      'cloud-init status --wait >/dev/null || true',
      'test -x /usr/local/lib/docker/cli-plugins/docker-buildx',
      "test -d /opt/kakeibo/.git || git clone -q $repository /opt/kakeibo",
      "git -C /opt/kakeibo fetch -q origin '$Ref'",
      'git -C /opt/kakeibo checkout -q --force FETCH_HEAD',
      "bash /opt/kakeibo/ops/aws/remote-deploy.sh $($stack.Region)"
    )
    Write-Host '確認が終わったら、必ず stop を実行してください'
  }
  'start' {
    $stack = Get-RequiredStack
    Start-Stack $stack
    Invoke-Remote $stack @(
      'export HOME=/root',
      'cd /opt/kakeibo',
      'docker compose -f compose.aws.yaml --env-file .env.aws up -d --wait >/dev/null 2>&1',
      "docker compose -f compose.aws.yaml --env-file .env.aws ps --format '{{.Service}}: {{.Status}}'"
    )
    Write-Host '起動しました。connect で開きます。2時間後に自動で停止します'
  }
  'stop' { Stop-Stack (Get-RequiredStack) }
  'status' { Show-Status (Get-RequiredStack) }
  'connect' {
    $stack = Get-RequiredStack
    # 転送は1回に1つのポートなので、API の分は裏で動かし、終了するときに止める
    $forward = @('ssm', 'start-session', '--target', $stack.Instance, '--document-name', 'AWS-StartPortForwardingSession', '--parameters')
    $api = Start-Process aws -ArgumentList ($forward + "portNumber=3001,localPortNumber=$ApiPort") -NoNewWindow -PassThru
    try {
      Write-Host "画面: http://localhost:$LocalPort  API: http://localhost:$ApiPort  終了は Ctrl+C です(停止はされません)"
      Invoke-Aws @forward "portNumber=3000,localPortNumber=$LocalPort"
    }
    finally {
      # aws が起動した転送のプログラムも一緒に止める
      if (-not $api.HasExited) { & taskkill /T /F /PID $api.Id | Out-Null }
    }
  }
  'ssh' {
    $stack = Get-RequiredStack
    $folder = Join-Path $HOME '.ssh'
    $key = Join-Path $folder 'kakeibo_ed25519'
    if (-not (Test-Path $key)) {
      New-Item -ItemType Directory -Force $folder | Out-Null
      & ssh-keygen -q -t ed25519 -N '""' -C kakeibo -f $key
      if ($LASTEXITCODE -ne 0) { throw 'SSH の鍵を作れませんでした' }
    }
    # 公開鍵は EC2 に登録せず、接続のたびに60秒だけ有効にする
    Invoke-Aws ec2-instance-connect send-ssh-public-key --instance-id $stack.Instance --instance-os-user ec2-user --ssh-public-key "file://$key.pub" --output text | Out-Null
    $proxy = 'ProxyCommand=aws ssm start-session --target %h --document-name AWS-StartSSHSession --parameters portNumber=%p'
    $options = @('-i', $key, '-o', $proxy, '-o', 'IdentitiesOnly=yes', '-o', 'StrictHostKeyChecking=accept-new', '-o', "UserKnownHostsFile=$key.known_hosts")
    # Windows PowerShell は、引数の中の二重引用符を落とすので、そのまま渡るようにする
    if ($Run) { & ssh @options "ec2-user@$($stack.Instance)" ($Run -replace '"', '\"') }
    else { & ssh @options "ec2-user@$($stack.Instance)" }
    if ($LASTEXITCODE -ne 0) { throw "ssh が失敗しました($LASTEXITCODE)" }
  }
  'destroy' {
    $stack = Get-RequiredStack
    Write-Host "削除するもの: EC2($($stack.Instance))、RDS($($stack.Database))と記録、ネットワークなど infra/ で作ったすべて"
    if ((Read-Host '削除するには delete と入力してください') -cne 'delete') {
      Write-Host '何も削除していません'
      return
    }
    # 停止中の RDS はスナップショットを作れないので、起動してから削除する
    Start-Stack $stack
    if ((Read-Host '最後のスナップショットを残しますか(クレジットを消費します) [y/N]') -eq 'y') {
      $snapshot = "kakeibo-final-$(Get-Date -Format yyyyMMddHHmmss)"
      Invoke-Aws rds create-db-snapshot --db-instance-identifier $stack.Database --db-snapshot-identifier $snapshot --output text | Out-Null
      Invoke-Aws rds wait db-snapshot-available --db-snapshot-identifier $snapshot
      Write-Host "残しました: $snapshot"
    }
    Invoke-Terraform destroy -input=false -auto-approve
  }
}
