# 毎日 3:00(日本時間)に停止する。停止した RDS は7日後に AWS が自動で起動するため、止め直す。
# すでに停止していれば、呼び出しが失敗するだけで何も起きない
resource "aws_iam_role" "scheduler" {
  name = "kakeibo-scheduler"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "scheduler.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = { StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id } }
    }]
  })
}

resource "aws_iam_role_policy" "scheduler" {
  name = "kakeibo-stop"
  role = aws_iam_role.scheduler.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = "rds:StopDBInstance", Resource = aws_db_instance.main.arn },
      { Effect = "Allow", Action = "ec2:StopInstances", Resource = aws_instance.app.arn }
    ]
  })
}

locals {
  stop_targets = {
    ec2 = { api = "ec2:stopInstances", input = { InstanceIds = [aws_instance.app.id] } }
    rds = { api = "rds:stopDBInstance", input = { DbInstanceIdentifier = aws_db_instance.main.identifier } }
  }
}

resource "aws_scheduler_schedule" "stop" {
  #checkov:skip=CKV_AWS_297:専用の KMS キーは月額がかかる。指定の中身はリソース名だけ

  for_each = local.stop_targets

  name                         = "kakeibo-stop-${each.key}"
  schedule_expression          = "cron(0 3 * * ? *)"
  schedule_expression_timezone = "Asia/Tokyo"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:${each.value.api}"
    role_arn = aws_iam_role.scheduler.arn
    input    = jsonencode(each.value.input)

    retry_policy {
      maximum_retry_attempts = 0
    }
  }

  depends_on = [aws_iam_role_policy.scheduler]
}
