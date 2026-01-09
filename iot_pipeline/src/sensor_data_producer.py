import boto3
import json
import time
import random
import os
from datetime import datetime, timezone

def generate_sensor_data(device_id: str):
    """Generates a single simulated sensor data point."""
    temperature = round(random.uniform(20.0, 30.0), 2)  # Celsius
    humidity = round(random.uniform(40.0, 60.0), 2)  # Percentage
    timestamp = datetime.now(timezone.utc).isoformat(timespec='seconds')

    return {
        "device_id": device_id,
        "timestamp": timestamp,
        "temperature_celsius": temperature,
        "humidity_percent": humidity,
    }

def upload_to_s3(bucket_name: str, data: dict, device_id: str):
    """Uploads a data point as a JSON file to S3."""
    s3_client = boto3.client('s3')
    
    # Generate a unique key for the S3 object
    # Format: device_id/YYYY/MM/DD/HH/MM/SS_uuid.json
    timestamp_str = datetime.now(timezone.utc).strftime("%Y/%m/%d/%H/%M/%S")
    key = f"{device_id}/{timestamp_str}_{random.getrandbits(32)}.json"
    
    try:
        s3_client.put_object(
            Bucket=bucket_name,
            Key=key,
            Body=json.dumps(data),
            ContentType='application/json'
        )
        print(f"Uploaded data for device {device_id} to s3://{bucket_name}/{key}")
    except Exception as e:
        print(f"Error uploading data: {e}")

if __name__ == "__main__":
    # Retrieve bucket name from environment variable
    s3_bucket_name = os.environ.get("RAW_DATA_BUCKET_NAME")
    if not s3_bucket_name:
        print("Error: RAW_DATA_BUCKET_NAME environment variable not set.")
        print("Please set it to the name of your S3 bucket (e.g., pharma-iot-raw-data-xxxxx).")
        exit(1)

    device_count = 3
    interval_seconds = 5 # Upload data every 5 seconds for simulation

    device_ids = [f"sensor-device-{i+1}" for i in range(device_count)]

    print(f"Starting sensor data simulation for {device_count} devices...")
    print(f"Uploading to S3 bucket: {s3_bucket_name}")
    print(f"Press Ctrl+C to stop.")

    try:
        while True:
            for device_id in device_ids:
                sensor_data = generate_sensor_data(device_id)
                upload_to_s3(s3_bucket_name, sensor_data, device_id)
            time.sleep(interval_seconds)
    except KeyboardInterrupt:
        print("\nSimulation stopped by user.")
