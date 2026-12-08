# Infrastructure de NexaNotes sur AWS (durcie conformément au TP 4)
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "eu-west-3"
}

variable "admin_cidr" {
  description = "CIDR autorise pour l'acces SSH d'administration"
  type        = string
  default     = "203.0.113.10/32"
}

# Clé KMS dédiée au chiffrement des exports
resource "aws_kms_key" "exports" {
  description             = "Cle KMS pour le chiffrement du bucket d'exports NexaNotes"
  deletion_window_in_days = 10
  enable_key_rotation     = true
}

# Bucket de journalisation des accès S3
resource "aws_s3_bucket" "exports_logs" {
  bucket = "nexanotes-exports-logs-demo"
}

resource "aws_s3_bucket_public_access_block" "exports_logs" {
  bucket = aws_s3_bucket.exports_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "exports_logs" {
  bucket = aws_s3_bucket.exports_logs.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "exports_logs" {
  bucket = aws_s3_bucket.exports_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.exports.arn
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "exports_logs" {
  bucket = aws_s3_bucket.exports_logs.id

  rule {
    id     = "expire-access-logs"
    status = "Enabled"

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    expiration {
      days = 365
    }
  }
}

# Bucket des exports de notes
resource "aws_s3_bucket" "exports" {
  bucket = "nexanotes-exports-demo"
}

resource "aws_s3_bucket_public_access_block" "exports" {
  bucket = aws_s3_bucket.exports.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "exports" {
  bucket = aws_s3_bucket.exports.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.exports.arn
    }
  }
}

resource "aws_s3_bucket_versioning" "exports" {
  bucket = aws_s3_bucket.exports.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "exports" {
  bucket = aws_s3_bucket.exports.id

  rule {
    id     = "expire-old-exports"
    status = "Enabled"

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    expiration {
      days = 90
    }
  }
}

resource "aws_s3_bucket_logging" "exports" {
  bucket = aws_s3_bucket.exports.id

  target_bucket = aws_s3_bucket.exports_logs.id
  target_prefix = "s3-access-logs/"
}

# Groupe de sécurité de la machine d'administration
resource "aws_security_group" "admin" {
  name        = "nexanotes-admin"
  description = "Acces administration restreint"

  ingress {
    description = "SSH depuis le poste d'administration uniquement"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    description = "Sortie HTTPS uniquement (mises a jour et API partenaires)"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
