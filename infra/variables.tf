variable "region" {
  description = "作る場所"
  type        = string
  default     = "ap-northeast-1"
}

# 無料プランで選べる種類にする
variable "instance_type" {
  description = "EC2 の種類。画面の組み立てにメモリが 2GB 必要"
  type        = string
  default     = "t3.small"
}

variable "db_instance_class" {
  description = "RDS の種類"
  type        = string
  default     = "db.t4g.micro"
}
