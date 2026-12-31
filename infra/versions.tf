terraform {
  # 秘密の値を state に残さない書き方(ephemeral と _wo)に 1.11 以上が必要
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "kakeibo"
      ManagedBy = "terraform"
    }
  }
}
