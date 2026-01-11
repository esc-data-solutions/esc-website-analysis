"""
Google Analytics Data Extractor Lambda Function

Fetches data from Google Analytics 4 (GA4) Reporting API and stores it in S3.
"""

import json
import os
import gzip
from datetime import datetime, timedelta
from typing import Dict, List, Any
import boto3
from google.analytics.data_v1beta import BetaAnalyticsDataClient
from google.analytics.data_v1beta.types import (
    RunReportRequest,
    DateRange,
    Dimension,
    Metric,
)
from google.oauth2 import service_account
import structlog

# Initialize AWS clients
s3_client = boto3.client('s3')
secrets_client = boto3.client('secretsmanager')

# Configure logging
logger = structlog.get_logger()

# Environment variables
S3_BUCKET = os.environ.get('S3_BUCKET', 'esc-analytics-data')
S3_RAW_PREFIX = os.environ.get('S3_RAW_PREFIX', 'raw/')
SECRET_NAME = os.environ.get('GA_SECRET_NAME', 'ga-service-account-key')
GA4_PROPERTY_ID = os.environ.get('GA4_PROPERTY_ID', '')  # Set via environment variable


def get_ga_credentials() -> Dict[str, Any]:
    """Retrieve Google Analytics service account credentials from AWS Secrets Manager."""
    try:
        response = secrets_client.get_secret_value(SecretId=SECRET_NAME)
        credentials = json.loads(response['SecretString'])
        logger.info("Successfully retrieved GA credentials from Secrets Manager")
        return credentials
    except Exception as e:
        logger.error("Failed to retrieve GA credentials", error=str(e))
        raise


def get_analytics_client(credentials: Dict[str, Any]) -> BetaAnalyticsDataClient:
    """Create and return a GA4 Analytics Data API client."""
    creds = service_account.Credentials.from_service_account_info(credentials)
    client = BetaAnalyticsDataClient(credentials=creds)
    logger.info("Created GA4 Analytics Data API client")
    return client


def fetch_ga_data(
    client: BetaAnalyticsDataClient,
    property_id: str,
    start_date: str,
    end_date: str,
    dimensions: List[str] = None,
    metrics: List[str] = None
) -> Dict[str, Any]:
    """
    Fetch data from Google Analytics 4 API.
    
    Args:
        client: GA4 Analytics Data API client
        property_id: GA4 property ID
        start_date: Start date in YYYY-MM-DD format
        end_date: End date in YYYY-MM-DD format
        dimensions: List of dimension names
        metrics: List of metric names
    
    Returns:
        Dictionary containing the report data
    """
    if dimensions is None:
        dimensions = [
            'date',
            'country',
            'city',
            'deviceCategory',
            'operatingSystem',
            'browser',
            'pagePath',
            'pageTitle',
            'source',
            'medium',
            'campaign',
        ]
    
    if metrics is None:
        metrics = [
            'sessions',
            'activeUsers',
            'newUsers',
            'screenPageViews',
            'averageSessionDuration',
            'bounceRate',
            'conversions',
            'totalRevenue',
        ]
    
    request = RunReportRequest(
        property=f"properties/{property_id}",
        date_ranges=[DateRange(start_date=start_date, end_date=end_date)],
        dimensions=[Dimension(name=dim) for dim in dimensions],
        metrics=[Metric(name=metric) for metric in metrics],
    )
    
    logger.info(
        "Fetching GA data",
        property_id=property_id,
        start_date=start_date,
        end_date=end_date,
    )
    
    response = client.run_report(request)
    
    # Convert response to dictionary
    data = {
        'dimension_headers': [h.name for h in response.dimension_headers],
        'metric_headers': [h.name for h in response.metric_headers],
        'rows': [],
        'row_count': response.row_count,
        'metadata': {
            'currency_code': response.metadata.currency_code,
            'time_zone': response.metadata.time_zone,
        }
    }
    
    for row in response.rows:
        row_data = {
            'dimension_values': [dv.value for dv in row.dimension_values],
            'metric_values': [mv.value for mv in row.metric_values],
        }
        data['rows'].append(row_data)
    
    logger.info("Successfully fetched GA data", row_count=response.row_count)
    return data


def upload_to_s3(data: Dict[str, Any], date: str) -> str:
    """
    Upload data to S3 in the raw layer.
    
    Args:
        data: Data dictionary to upload
        date: Date string in YYYY-MM-DD format
    
    Returns:
        S3 key of the uploaded file
    """
    timestamp = datetime.utcnow().strftime('%Y%m%d_%H%M%S')
    s3_key = f"{S3_RAW_PREFIX}date={date}/ga_data_{date}_{timestamp}.json.gz"
    
    # Convert to JSON and compress
    json_data = json.dumps(data, default=str)
    compressed_data = gzip.compress(json_data.encode('utf-8'))
    
    # Upload to S3
    s3_client.put_object(
        Bucket=S3_BUCKET,
        Key=s3_key,
        Body=compressed_data,
        ContentType='application/json',
        ContentEncoding='gzip',
        ServerSideEncryption='AES256',
    )
    
    logger.info("Uploaded data to S3", bucket=S3_BUCKET, key=s3_key)
    return s3_key


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Lambda handler function.
    
    Event can contain:
    - date: Specific date to fetch (YYYY-MM-DD), defaults to yesterday
    - property_id: GA4 property ID (overrides environment variable)
    """
    try:
        # Determine date to fetch (defaults to yesterday)
        if 'date' in event:
            fetch_date = event['date']
        else:
            fetch_date = (datetime.utcnow() - timedelta(days=1)).strftime('%Y-%m-%d')
        
        # Get property ID
        property_id = event.get('property_id', GA4_PROPERTY_ID)
        if not property_id:
            raise ValueError("GA4_PROPERTY_ID must be set in environment or event")
        
        logger.info("Starting GA data extraction", date=fetch_date, property_id=property_id)
        
        # Get credentials and create client
        credentials = get_ga_credentials()
        client = get_analytics_client(credentials)
        
        # Fetch data
        data = fetch_ga_data(
            client=client,
            property_id=property_id,
            start_date=fetch_date,
            end_date=fetch_date,
        )
        
        # Upload to S3
        s3_key = upload_to_s3(data, fetch_date)
        
        return {
            'statusCode': 200,
            'body': {
                'message': 'Successfully extracted GA data',
                'date': fetch_date,
                's3_key': s3_key,
                'row_count': data['row_count'],
            }
        }
    
    except Exception as e:
        logger.error("Error in lambda handler", error=str(e), exc_info=True)
        return {
            'statusCode': 500,
            'body': {
                'message': 'Error extracting GA data',
                'error': str(e),
            }
        }

