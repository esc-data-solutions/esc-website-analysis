"""
Data Transformer Lambda Function

Transforms raw JSON data from S3 raw layer to Parquet format in processed layer.
"""

import json
import gzip
import os
from datetime import datetime
from typing import Dict, Any, List
import boto3
import pandas as pd
import pyarrow as pa
import pyarrow.parquet as pq
from io import BytesIO
import structlog

# Initialize AWS clients
s3_client = boto3.client('s3')

# Configure logging
logger = structlog.get_logger()

# Environment variables
S3_BUCKET = os.environ.get('S3_BUCKET', 'esc-analytics-data')
S3_RAW_PREFIX = os.environ.get('S3_RAW_PREFIX', 'raw/')
S3_PROCESSED_PREFIX = os.environ.get('S3_PROCESSED_PREFIX', 'processed/')


def extract_date_from_key(s3_key: str) -> str:
    """Extract date from S3 key (format: raw/date=YYYY-MM-DD/file.json.gz)."""
    parts = s3_key.split('/')
    for part in parts:
        if part.startswith('date='):
            return part.replace('date=', '')
    raise ValueError(f"Could not extract date from S3 key: {s3_key}")


def download_from_s3(bucket: str, key: str) -> Dict[str, Any]:
    """Download and decompress JSON file from S3."""
    logger.info("Downloading file from S3", bucket=bucket, key=key)
    
    response = s3_client.get_object(Bucket=bucket, Key=key)
    compressed_data = response['Body'].read()
    json_data = gzip.decompress(compressed_data)
    data = json.loads(json_data.decode('utf-8'))
    
    logger.info("Successfully downloaded and parsed JSON", row_count=data.get('row_count', 0))
    return data


def transform_to_dataframe(data: Dict[str, Any]) -> pd.DataFrame:
    """
    Transform GA API response to pandas DataFrame.
    
    Flattens the nested structure into a flat table.
    """
    rows = []
    dimension_headers = data.get('dimension_headers', [])
    metric_headers = data.get('metric_headers', [])
    
    for row in data.get('rows', []):
        row_dict = {}
        
        # Add dimensions
        for i, dim_value in enumerate(row.get('dimension_values', [])):
            if i < len(dimension_headers):
                row_dict[dimension_headers[i]] = dim_value
        
        # Add metrics (convert to appropriate types)
        for i, metric_value in enumerate(row.get('metric_values', [])):
            if i < len(metric_headers):
                metric_name = metric_headers[i]
                # Try to convert to numeric, keep as string if fails
                try:
                    row_dict[metric_name] = float(metric_value) if metric_value else 0.0
                except (ValueError, TypeError):
                    row_dict[metric_name] = metric_value
        
        rows.append(row_dict)
    
    df = pd.DataFrame(rows)
    
    # Convert date column to datetime if it exists
    if 'date' in df.columns:
        df['date'] = pd.to_datetime(df['date'], format='%Y%m%d', errors='coerce')
    
    # Convert numeric columns
    numeric_columns = [
        'sessions', 'activeUsers', 'newUsers', 'screenPageViews',
        'averageSessionDuration', 'bounceRate', 'conversions', 'totalRevenue'
    ]
    for col in numeric_columns:
        if col in df.columns:
            df[col] = pd.to_numeric(df[col], errors='coerce').fillna(0)
    
    logger.info("Transformed data to DataFrame", shape=df.shape)
    return df


def upload_parquet_to_s3(df: pd.DataFrame, date: str) -> str:
    """
    Convert DataFrame to Parquet and upload to S3 processed layer.
    
    Args:
        df: DataFrame to upload
        date: Date string in YYYY-MM-DD format
    
    Returns:
        S3 key of the uploaded file
    """
    s3_key = f"{S3_PROCESSED_PREFIX}date={date}/ga_data_{date}.parquet"
    
    # Convert DataFrame to Parquet in memory
    table = pa.Table.from_pandas(df)
    buffer = BytesIO()
    pq.write_table(table, buffer, compression='snappy')
    buffer.seek(0)
    
    # Upload to S3
    s3_client.put_object(
        Bucket=S3_BUCKET,
        Key=s3_key,
        Body=buffer.getvalue(),
        ContentType='application/parquet',
        ServerSideEncryption='AES256',
    )
    
    logger.info("Uploaded Parquet file to S3", bucket=S3_BUCKET, key=s3_key)
    return s3_key


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Lambda handler function.
    
    Triggered by S3 event when a new file is uploaded to the raw layer.
    """
    try:
        # Extract S3 event information
        records = event.get('Records', [])
        if not records:
            logger.warning("No records in event")
            return {
                'statusCode': 400,
                'body': {'message': 'No records in event'}
            }
        
        results = []
        
        for record in records:
            # Get S3 object information
            s3_info = record.get('s3', {})
            bucket = s3_info.get('bucket', {}).get('name', S3_BUCKET)
            key = s3_info.get('object', {}).get('key', '')
            
            if not key or not key.endswith('.json.gz'):
                logger.warning("Skipping non-JSON file", key=key)
                continue
            
            logger.info("Processing file", bucket=bucket, key=key)
            
            # Extract date from key
            date = extract_date_from_key(key)
            
            # Download and parse JSON
            data = download_from_s3(bucket, key)
            
            # Transform to DataFrame
            df = transform_to_dataframe(data)
            
            if df.empty:
                logger.warning("DataFrame is empty, skipping upload")
                continue
            
            # Upload as Parquet
            s3_key = upload_parquet_to_s3(df, date)
            
            results.append({
                'source_key': key,
                'processed_key': s3_key,
                'row_count': len(df),
            })
        
        return {
            'statusCode': 200,
            'body': {
                'message': 'Successfully transformed data',
                'results': results,
            }
        }
    
    except Exception as e:
        logger.error("Error in lambda handler", error=str(e), exc_info=True)
        return {
            'statusCode': 500,
            'body': {
                'message': 'Error transforming data',
                'error': str(e),
            }
        }

