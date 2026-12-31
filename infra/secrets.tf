# 秘密の値はここで作り、SSM Parameter Store(標準は無料)に暗号化して置く。
# ephemeral と value_wo を使うので、state にも画面の表示にも残らない
ephemeral "random_password" "secret" {
  for_each = local.secret_lengths

  length  = each.value
  special = false
}

locals {
  secret_lengths = {
    db-admin-password = 32
    db-password       = 32
    secret-key-base   = 128
  }
}

resource "aws_ssm_parameter" "secret" {
  #checkov:skip=CKV_AWS_337:専用の KMS キーは月額がかかるため、AWS 管理のキーで暗号化する

  for_each = local.secret_lengths

  name             = "/kakeibo/${each.key}"
  type             = "SecureString"
  value_wo         = ephemeral.random_password.secret[each.key].result
  value_wo_version = 1
}

# RDS には、保存した値を読み直して渡す(途中で失敗してやり直しても、値がずれない)
ephemeral "aws_ssm_parameter" "db_admin_password" {
  arn = aws_ssm_parameter.secret["db-admin-password"].arn
}

resource "aws_ssm_parameter" "db_host" {
  #checkov:skip=CKV2_AWS_34:接続先の名前で、秘密の値ではない
  #checkov:skip=CKV_AWS_337:接続先の名前で、秘密の値ではない

  name  = "/kakeibo/db-host"
  type  = "String"
  value = aws_db_instance.main.address
}
