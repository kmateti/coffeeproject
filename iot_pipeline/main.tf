terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-2"
  profile = "home"
}

resource "random_pet" "suffix" {
  length = 2
}

resource "aws_s3_bucket" "raw_data" {
  # Bucket names must be globally unique
  bucket = "pharma-iot-raw-data-${random_pet.suffix.id}"
  force_destroy = true

  tags = {
    Name        = "Pharma IoT Raw Data"
    Project     = "IoT Data Pipeline"
    ManagedBy   = "Terraform"
  }
}

output "raw_data_bucket_name" {
  description = "The name of the S3 bucket for raw IoT data."
  value       = aws_s3_bucket.raw_data.bucket
}

#----------------------------------------------------
# Resources for Lambda Data Processor
#----------------------------------------------------

# 1. New S3 bucket for processed data
resource "aws_s3_bucket" "processed_data" {
  bucket = "pharma-iot-processed-data-${random_pet.suffix.id}"
  force_destroy = true

  tags = {
    Name        = "Pharma IoT Processed Data"
    Project     = "IoT Data Pipeline"
    ManagedBy   = "Terraform"
  }
}

# 2. IAM Role for Lambda Function
data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_exec_role" {
  name               = "iot-lambda-exec-role-${random_pet.suffix.id}"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

# 3. IAM Policy for Lambda Function
data "aws_iam_policy_document" "lambda_s3_policy" {
  statement {
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.raw_data.arn}/*"]
  }
  statement {
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.processed_data.arn}/*"]
  }
  statement {
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["arn:aws:logs:*:*:*"]
  }
}

resource "aws_iam_role_policy" "lambda_s3_policy" {
  name   = "iot-lambda-s3-policy-${random_pet.suffix.id}"
  role   = aws_iam_role.lambda_exec_role.id
  policy = data.aws_iam_policy_document.lambda_s3_policy.json
}

# 4. Lambda Function
resource "aws_lambda_function" "iot_processor" {
  function_name = "iot-data-processor-${random_pet.suffix.id}"
  role          = aws_iam_role.lambda_exec_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.11"

  # We will create this zip file in the next step
  filename         = "lambda_package.zip"
  source_code_hash = filebase64sha256("lambda_package.zip")

  environment {
    variables = {
      PROCESSED_BUCKET_NAME = aws_s3_bucket.processed_data.bucket
    }
  }

  # Add a dependency on the policy to ensure it's created first
  depends_on = [aws_iam_role_policy.lambda_s3_policy]
}

# 5. S3 Bucket Notification to trigger Lambda
resource "aws_lambda_permission" "s3_trigger" {
  statement_id  = "AllowExecutionFromS3"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.iot_processor.arn
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.raw_data.arn
}

resource "aws_s3_bucket_notification" "bucket_notification" {
  bucket = aws_s3_bucket.raw_data.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.iot_processor.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = ""
    filter_suffix       = ".json"
  }

  # Add a dependency on the permission to ensure it's created first
  depends_on = [aws_lambda_permission.s3_trigger]
}

output "processed_data_bucket_name" {
  description = "The name of the S3 bucket for processed IoT data."
  value       = aws_s3_bucket.processed_data.bucket
}
