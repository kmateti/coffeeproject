import json
import boto3
import os
from datetime import datetime, timezone

s3_client = boto3.client('s3')

def lambda_handler(event, context):
    """
    This function is triggered by an S3 event. It reads a raw JSON file,
    adds a processing timestamp, and writes it to a processed data bucket.
    """
    # Get the processed data bucket name from an environment variable
    # We will set this in the Terraform configuration later.
    processed_bucket_name = os.environ.get('PROCESSED_BUCKET_NAME')
    if not processed_bucket_name:
        raise ValueError("PROCESSED_BUCKET_NAME environment variable not set!")

    try:
        # 1. Get the source bucket and key from the S3 event
        source_bucket = event['Records'][0]['s3']['bucket']['name']
        source_key = event['Records'][0]['s3']['object']['key']

        print(f"Processing s3://{source_bucket}/{source_key}")

        # 2. Download and read the raw JSON file
        response = s3_client.get_object(Bucket=source_bucket, Key=source_key)
        raw_data = json.loads(response['Body'].read().decode('utf-8'))

        # 3. Transform the data (add a processed timestamp)
        processed_data = raw_data.copy()
        processed_data['processed_timestamp'] = datetime.now(timezone.utc).isoformat(timespec='seconds')
        
        # 4. Upload the processed data to the destination bucket
        # Use the same key as the source for simplicity
        destination_key = source_key
        s3_client.put_object(
            Bucket=processed_bucket_name,
            Key=destination_key,
            Body=json.dumps(processed_data),
            ContentType='application/json'
        )
        
        print(f"Successfully processed and uploaded to s3://{processed_bucket_name}/{destination_key}")
        
        return {
            'statusCode': 200,
            'body': json.dumps('Processing successful!')
        }

    except Exception as e:
        print(f"Error processing file: {e}")
        raise e
