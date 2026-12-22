terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  type    = string
  default = "eu-central-1"
}

variable "bucket_name" {
  type    = string
  default = "msp-customer-a-veeam-immutable-2026"
}

# Offsite S3 Backup Bucket with Object Lock enabled (Ransomware WORM protection)
resource "aws_s3_bucket" "veeam_immutable_bucket" {
  bucket              = var.bucket_name
  object_lock_enabled = true

  tags = {
    Environment = "Production-DR"
    Customer    = "Customer-A"
    ManagedBy   = "Terraform"
  }
}

resource "aws_s3_bucket_versioning" "veeam_versioning" {
  bucket = aws_s3_bucket.veeam_immutable_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_object_lock_configuration" "veeam_lock_rule" {
  bucket = aws_s3_bucket.veeam_immutable_bucket.id

  rule {
    default_retention {
      mode = "COMPLIANCE"
      days = 30
    }
  }
}

# Block all public access (Zero-Trust Security)
resource "aws_s3_bucket_public_access_block" "veeam_public_block" {
  bucket                  = aws_s3_bucket.veeam_immutable_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
