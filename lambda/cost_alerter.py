import boto3
import os
from datetime import datetime, timedelta

def lambda_handler(event, context):
    # Get environment variables set by Terraform
    sns_topic_arn = os.environ['SNS_TOPIC_ARN']
    cost_threshold = float(os.environ['COST_THRESHOLD'])

    # Set up AWS clients
    ce_client = boto3.client('ce')
    sns_client = boto3.client('sns')

    # Get yesterday's date range
    # Cost Explorer works in full days so we check yesterday's spend
    today = datetime.utcnow().date()
    yesterday = today - timedelta(days=1)

    # Pull yesterday's total cost from Cost Explorer
    response = ce_client.get_cost_and_usage(
        TimePeriod={
            'Start': str(yesterday),
            'End': str(today)
        },
        Granularity='DAILY',
        Metrics=['UnblendedCost']
    )

    # Parse the cost from the response
    cost = float(response['ResultsByTime'][0]['Total']['UnblendedCost']['Amount'])
    unit = response['ResultsByTime'][0]['Total']['UnblendedCost']['Unit']

    print(f"Yesterday's spend: {cost:.2f} {unit}")
    print(f"Threshold: {cost_threshold:.2f} {unit}")

    # If spend exceeds threshold, send an alert
    if cost > cost_threshold:
        message = (
            f"⚠️ AWS Cost Alert\n\n"
            f"Yesterday's spend: ${cost:.2f}\n"
            f"Your threshold: ${cost_threshold:.2f}\n\n"
            f"Log into the AWS Console to review your usage:\n"
            f"https://console.aws.amazon.com/cost-management/home"
        )

        sns_client.publish(
            TopicArn=sns_topic_arn,
            Subject="AWS Cost Alert - Threshold Exceeded",
            Message=message
        )

        print("Alert sent successfully")
    else:
        print("Spend is within threshold, no alert sent")

    return {
        'statusCode': 200,
        'cost': cost,
        'threshold': cost_threshold,
        'alert_sent': cost > cost_threshold
    }