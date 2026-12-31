#!/bin/bash
# EC2 を作った最初の起動で1回だけ動く。アプリの配置は ops/aws/remote-deploy.sh が行う
set -euxo pipefail

# 起動のたびに2時間後、RDS と EC2 を停止する(止め忘れを防ぐ)。最初に設定しておく
cat >/usr/local/bin/kakeibo-autostop <<'SCRIPT'
#!/bin/bash
aws rds stop-db-instance --region ${region} --db-instance-identifier ${db_identifier} || true
shutdown -h now
SCRIPT
chmod 755 /usr/local/bin/kakeibo-autostop

cat >/etc/systemd/system/kakeibo-autostop.service <<'UNIT'
[Unit]
Description=Stop RDS and this instance

[Service]
Type=oneshot
ExecStart=/usr/local/bin/kakeibo-autostop
UNIT

cat >/etc/systemd/system/kakeibo-autostop.timer <<'UNIT'
[Unit]
Description=Stop 2 hours after boot

[Timer]
OnBootSec=2h

[Install]
WantedBy=timers.target
UNIT
systemctl daemon-reload
systemctl enable --now kakeibo-autostop.timer

# 組み立てでメモリが足りなくならないように、スワップを足す
dd if=/dev/zero of=/swapfile bs=1M count=2048
chmod 600 /swapfile
mkswap /swapfile
swapon /swapfile
echo '/swapfile none swap sw 0 0' >>/etc/fstab

dnf install -y docker git
systemctl enable --now docker

# compose と buildx は Amazon Linux の部品にないので、版を決めて取得し、中身を確かめる
plugins=/usr/local/lib/docker/cli-plugins
mkdir -p "$plugins"
curl -fsSL -o "$plugins/docker-compose" https://github.com/docker/compose/releases/download/v5.8.1/docker-compose-linux-x86_64
curl -fsSL -o "$plugins/docker-buildx" https://github.com/docker/buildx/releases/download/v0.39.1/buildx-v0.39.1.linux-amd64
sha256sum -c <<SUMS
cf2713394ca63900da5d00e0be12045634cea93a504e1ab2f2ae24eed7f2d359  $plugins/docker-compose
903090816da68f8bc1a2ff5346dd163a5adacfce4548d003c75df42cd47a9bf4  $plugins/docker-buildx
SUMS
chmod 755 "$plugins/docker-compose" "$plugins/docker-buildx"
