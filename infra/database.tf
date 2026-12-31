resource "aws_db_subnet_group" "main" {
  name       = "kakeibo"
  subnet_ids = [for subnet in aws_subnet.private : subnet.id]
}

resource "aws_db_instance" "main" {
  #checkov:skip=CKV_AWS_157:無料の範囲で使うため、Multi-AZ にしない
  #checkov:skip=CKV_AWS_293:削除は確認してから行う運用にし、Terraform で削除できるようにする
  #checkov:skip=CKV_AWS_161:アプリは専用の利用者のパスワードで接続し、EC2 からしか届かない
  #checkov:skip=CKV_AWS_118:拡張モニタリングは追加の料金がかかる
  #checkov:skip=CKV_AWS_129:ログの CloudWatch への出力は追加の料金がかかる

  identifier     = "kakeibo-db"
  engine         = "mysql"
  engine_version = "9.7"
  instance_class = var.db_instance_class

  # 最小の大きさ。自動では増やさない
  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name             = "kakeibo_production"
  username            = "admin"
  password_wo         = ephemeral.aws_ssm_parameter.db_admin_password.value
  password_wo_version = 1

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  availability_zone      = "${var.region}a"
  publicly_accessible    = false
  multi_az               = false

  # 無料プランで指定できる長さ
  backup_retention_period = 1
  copy_tags_to_snapshot   = true

  # 追加の料金がかかる機能は使わない
  engine_lifecycle_support     = "open-source-rds-extended-support-disabled"
  performance_insights_enabled = false
  monitoring_interval          = 0

  apply_immediately          = true
  auto_minor_version_upgrade = true
  # 削除の前のスナップショットは、ops/aws/kakeibo.ps1 の destroy で聞いて作る
  skip_final_snapshot = true
}
