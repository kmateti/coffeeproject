# AWS IoT Data Processing Pipeline

This project demonstrates a simple, event-driven data processing pipeline on AWS using Terraform for infrastructure, a Python script for simulating IoT sensor data, and an AWS Lambda function for real-time processing.

## Project Goal

The goal of this pipeline is to:
1.  **Simulate** sensor data (e.g., temperature, humidity) and upload it to an S3 "raw" data bucket.
2.  **Automatically trigger** an AWS Lambda function when new data arrives in the raw bucket.
3.  **Process** the raw data (e.g., add a timestamp) using the Lambda function.
4.  **Store** the processed data in a separate S3 "processed" data bucket.

## Architecture

```
[Docker Container (Python Producer)] ---writes JSON---> [S3 Bucket (Raw Data)]
                                                            |
                                                            | (S3 Event Trigger)
                                                            V
                                                          [AWS Lambda Function] ---writes JSON---> [S3 Bucket (Processed Data)]
```

## Prerequisites

Before you begin, ensure you have the following installed and configured:

*   **AWS CLI v2:** Installed and configured with an AWS account (preferably using AWS SSO).
*   **Terraform:** Installed.
*   **Docker Desktop:** Installed and running (with WSL Integration enabled if on Windows).
*   **Python 3.9+:** Installed.
*   **pip:** Python package installer.

## Setup and Deployment

### 1. AWS CLI SSO Configuration

If you haven't already, configure your AWS CLI for SSO access.

1.  **Enable IAM Identity Center:** In the AWS Console, search for "IAM Identity Center" and enable it. Copy your "AWS access portal URL".
2.  **Configure CLI:**
    ```bash
    aws configure sso
    ```
    Follow the prompts:
    *   Enter your SSO start URL and region.
    *   Log in via the browser.
    *   Select your AWS account and `AWSAdministratorAccess` (or your chosen permission set).
    *   Choose a profile name (e.g., `default` or `personal-dev`).
3.  **Assign Permissions:** In the AWS Console -> IAM Identity Center -> AWS Accounts, assign your SSO user to your AWS account with the `AWSAdministratorAccess` permission set.
4.  **Log in:**
    ```bash
    aws sso login [--profile your-profile-name]
    ```

### 2. Deploy AWS Infrastructure with Terraform

Navigate to the `iot_pipeline` directory.

```bash
cd iot_pipeline
```

1.  **Initialize Terraform:**
    ```bash
    terraform init
    ```
2.  **Apply the Configuration:**
    ```bash
    terraform apply
    ```
    Type `yes` when prompted. This will create:
    *   An S3 bucket for raw data.
    *   An S3 bucket for processed data.
    *   An IAM role and policy for the Lambda function.
    *   The Lambda function itself (using the `lambda_package.zip` we'll create next).
    *   An S3 event notification to trigger the Lambda.

3.  **Get S3 Bucket Names:**
    ```bash
    terraform output raw_data_bucket_name
    terraform output processed_data_bucket_name
    ```
    Note these names for the next steps.

### 3. Prepare and Run the Python Data Producer

This script simulates sensor data and uploads it to your raw S3 bucket.

1.  **Install Python Dependencies:**
    ```bash
    cd src
    pip install boto3
    cd ../
    ```
2.  **Set Environment Variables:**
    Replace `<YOUR_S3_RAW_BUCKET_NAME>` and `<YOUR_AWS_PROFILE_NAME>` with your actual values.
    ```bash
    export RAW_DATA_BUCKET_NAME="<YOUR_S3_RAW_BUCKET_NAME>"
    export AWS_PROFILE="<YOUR_AWS_PROFILE_NAME>" # Only if using a non-default profile
    ```
3.  **Run the Producer Script:**
    ```bash
    python src/sensor_data_producer.py
    ```
    You should see "Uploaded data..." messages. Press `Ctrl+C` to stop.

### 4. Containerize and Run the Data Producer with Docker

This makes your producer portable and reproducible.

1.  **Build the Docker Image:**
    ```bash
    docker build -t sensor-data-producer .
    ```
2.  **Run the Docker Container:**
    (Ensure your `AWS_PROFILE` and `RAW_DATA_BUCKET_NAME` are exported in your current shell)
    ```bash
    docker run -d \
      --name my-sensor-producer \
      -e RAW_DATA_BUCKET_NAME="${RAW_DATA_BUCKET_NAME}" \
      -e AWS_PROFILE="${AWS_PROFILE}" \
      -v ~/.aws/config:/root/.aws/config:ro \
      -v ~/.aws/sso/cache:/root/.aws/sso/cache:ro \
      sensor-data-producer
    ```
    *   `-d`: Runs in detached (background) mode.
    *   `-v`: Mounts your local AWS config and SSO cache into the container for authentication.
3.  **Check Logs:**
    ```bash
    docker logs my-sensor-producer
    ```
    You should see "Uploaded data..." messages.

### 5. Create Lambda Deployment Package

The Lambda function needs to be packaged into a `.zip` file.

```bash
cd iot_pipeline/src
zip ../lambda_package.zip lambda_function.py
cd ../
```

### 6. Redeploy Terraform to Update Lambda

You need to apply Terraform again to ensure the Lambda function resource picks up the newly created `lambda_package.zip` and the `PROCESSED_BUCKET_NAME` environment variable.

```bash
terraform apply
```
Type `yes` when prompted.

## Verification

1.  **S3 Raw Data Bucket:** Check `s3://<YOUR_S3_RAW_BUCKET_NAME>` in the AWS Console. You should see JSON files arriving from your producer.
2.  **S3 Processed Data Bucket:** Check `s3://<YOUR_S3_PROCESSED_BUCKET_NAME>` in the AWS Console. You should see JSON files appearing here shortly after they land in the raw bucket, with an added `processed_timestamp`.
3.  **Lambda Logs:** In the AWS Console, navigate to Lambda -> `iot-data-processor-xxxxx` -> Monitor tab -> "View logs in CloudWatch". You should see messages indicating successful processing or any errors.

## Cleanup

To avoid incurring AWS costs, it's crucial to clean up all resources.

1.  **Stop Docker Container:**
    ```bash
    docker stop my-sensor-producer
    docker rm my-sensor-producer
    ```
2.  **Destroy AWS Resources:**
    Since we enabled `force_destroy = true` on the S3 buckets, this command will empty them and then delete all resources.
    ```bash
    terraform destroy
    ```
    Type `yes` when prompted.

---
**Note:** This README was generated by Gemini.
