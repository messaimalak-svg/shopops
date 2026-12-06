
import json
import os
import uuid
import boto3
from datetime import datetime, timezone
from decimal import Decimal

dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")

INCIDENTS_TABLE = os.environ["INCIDENTS_TABLE"]
REPORTS_BUCKET = os.environ["REPORTS_BUCKET"]


def lambda_handler(event, context):
    table = dynamodb.Table(INCIDENTS_TABLE)

    for record in event.get("Records", []):
        message = record.get("Sns", {}).get("Message", "{}")

        try:
            alarm_data = json.loads(message, parse_float=Decimal)
        except json.JSONDecodeError:
            alarm_data = {"message": message}

        incident_id = str(uuid.uuid4())
        timestamp = datetime.now(timezone.utc).isoformat()

        incident = {
            "id": incident_id,
            "timestamp": timestamp,
            "source": "CloudWatch",
            "alarm_name": alarm_data.get("AlarmName", "Unknown"),
            "description": alarm_data.get(
                "NewStateReason", "CPU utilization threshold exceeded"
            ),
            "state": alarm_data.get("NewStateValue", "ALARM"),
            "details": alarm_data,
        }

        table.put_item(Item=incident)

        report_key = f"incidents/{timestamp[:10]}/{incident_id}.json"

        s3.put_object(
            Bucket=REPORTS_BUCKET,
            Key=report_key,
            Body=json.dumps(incident, default=str, indent=2),
            ContentType="application/json",
        )

    return {
        "statusCode": 200,
        "body": json.dumps({"message": "Incident processed successfully"}),
    }
