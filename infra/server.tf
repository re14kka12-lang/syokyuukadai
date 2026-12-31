data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_iam_role" "app" {
  name = "kakeibo-app"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_caller_identity" "current" {}

locals {
  parameters_arn = "arn:aws:ssm:${var.region}:${data.aws_caller_identity.current.account_id}:parameter/kakeibo/*"
}

resource "aws_iam_role_policy" "app" {
  name = "kakeibo-app"
  role = aws_iam_role.app.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ssm:GetParameter", "ssm:GetParameters"]
        Resource = local.parameters_arn
      },
      {
        # 上の管理ポリシーは全部の値を読めるので、ほかのプロジェクトの値は拒否する
        Effect      = "Deny"
        Action      = ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"]
        NotResource = local.parameters_arn
      },
      {
        # 2時間後の自動停止で、RDS も止める
        Effect   = "Allow"
        Action   = "rds:StopDBInstance"
        Resource = aws_db_instance.main.arn
      }
    ]
  })
}

resource "aws_iam_instance_profile" "app" {
  name = "kakeibo-app"
  role = aws_iam_role.app.name
}

resource "aws_instance" "app" {
  #checkov:skip=CKV_AWS_88:NAT Gateway を使わず外へ通信するために必要。受信は1つも許可しない
  #checkov:skip=CKV_AWS_126:詳細モニタリングは追加の料金がかかる
  #checkov:skip=CKV_AWS_135:t3 は指定しなくても EBS 最適化になる

  ami                         = data.aws_ssm_parameter.ami.insecure_value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.app.name
  associate_public_ip_address = true

  # OS の中で電源を切ったら、削除ではなく停止にする
  instance_initiated_shutdown_behavior = "stop"

  user_data = templatefile("${path.module}/user_data.sh", {
    region        = var.region
    db_identifier = aws_db_instance.main.identifier
  })
  user_data_replace_on_change = true

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_size = 16
    volume_type = "gp3"
    encrypted   = true
  }

  tags = { Name = "kakeibo-app" }

  # 新しい OS のイメージが出ても、作り直さない。
  # 停止中は公開 IP がないため、差と判断して作り直さないようにする
  lifecycle {
    ignore_changes = [ami, associate_public_ip_address]
  }

  depends_on = [aws_route_table_association.public, aws_iam_role_policy.app]
}
