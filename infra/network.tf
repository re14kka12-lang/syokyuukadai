# ほかのプロジェクトと分けるため、専用のネットワークを作る。
# NAT Gateway と Elastic IP は、停止中も料金がかかるので使わない
resource "aws_vpc" "main" {
  #checkov:skip=CKV2_AWS_11:フローログは保存の料金がかかる

  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "kakeibo-vpc" }
}

# 使わない既定のセキュリティグループは、何も通さない状態にする
resource "aws_default_security_group" "main" {
  vpc_id = aws_vpc.main.id
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "kakeibo-igw" }
}

# EC2 用。外への通信(部品の取得と SSM)のために、起動中だけ公開 IP が付く
resource "aws_subnet" "public" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.20.1.0/24"
  availability_zone = "${var.region}a"
  tags              = { Name = "kakeibo-public" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = { Name = "kakeibo-public" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# RDS 用。インターネットに出る経路はない。RDS の決まりで2つの場所が必要
resource "aws_subnet" "private" {
  for_each = { a = "10.20.11.0/24", c = "10.20.12.0/24" }

  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value
  availability_zone = "${var.region}${each.key}"
  tags              = { Name = "kakeibo-private-${each.key}" }
}

# 受信は1つも許可しない。画面は SSM のポート転送で開く
resource "aws_security_group" "app" {
  name        = "kakeibo-app"
  description = "kakeibo app server (no inbound)"
  vpc_id      = aws_vpc.main.id
}

resource "aws_vpc_security_group_egress_rule" "app" {
  description       = "outbound to AWS APIs and package downloads"
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "db" {
  name        = "kakeibo-db"
  description = "kakeibo database (from app server only)"
  vpc_id      = aws_vpc.main.id
}

resource "aws_vpc_security_group_ingress_rule" "db" {
  description                  = "MySQL from the app server only"
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
}
