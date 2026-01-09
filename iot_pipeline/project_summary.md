# Project Summary: IoT Data Pipeline

## Current Project State

*   **Goal:** Building an IoT data pipeline on AWS (starting with a pharma manufacturing use case).
*   **Infrastructure (Terraform):** We successfully provisioned an S3 bucket (`pharma-iot-raw-data-xxxxx`) for raw sensor data in your AWS account using Terraform.
*   **Data Producer (Python):** You have a Python script (`iot_pipeline/src/sensor_data_producer.py`) that simulates sensor data and uploads it to this S3 bucket.
*   **Containerization (Docker):** We've containerized this Python script into a Docker image (`sensor-data-producer`) and you've successfully run it as a Docker container, uploading data.

## Key things to remember for resuming

*   Ensure your **AWS SSO session is active** (`aws sso login --profile <your-profile-name>`) before running any AWS-related commands or starting the Docker container.
*   The **Docker container** (`my-sensor-producer`) might still be running in the background if you left it in detached mode (`-d`). You can stop it with `docker stop my-sensor-producer`.

## Next Step

Tomorrow, we will move on to **Step 4: Processing (AWS Lambda)**. We'll set up a Lambda function that automatically triggers whenever new data lands in your S3 raw data bucket, processes it, and stores it in another location.

# 1. Ensure your SSO session is active
aws sso login --profile your-profile-name

# 2. Get your S3 bucket name (if you don't have it handy)
terraform output raw_data_bucket_name

# 3. Set the environment variables in your current shell
export RAW_DATA_BUCKET_NAME="<YOUR_S3_BUCKET_NAME>"
export AWS_PROFILE="<your-profile-name>" # Only if you are using a non-default profile

# 4. Run the Docker container
# The -e flags pass environment variables from your shell to the container
# The --name flag gives your container a readable name
# The -d flag runs the container in detached mode (in the background)
docker run -d \
    --name my-sensor-producer \
    -e RAW_DATA_BUCKET_NAME="${RAW_DATA_BUCKET_NAME}" \
    -e AWS_PROFILE="${AWS_PROFILE}" \
    -v ~/.aws/config:/root/.aws/config:ro \
    -v ~/.aws/sso/cache:/root/.aws/sso/cache:ro \
    sensor-data-producer