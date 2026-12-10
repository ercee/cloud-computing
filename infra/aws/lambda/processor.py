import os
import urllib.parse
from datetime import datetime, timezone

import boto3

s3 = boto3.client("s3")
table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])


def handler(event, _context):
    """Record metadata for each uploaded object. Key: uploads/<user>/<name>."""
    for rec in event["Records"]:
        bucket = rec["s3"]["bucket"]["name"]
        key = urllib.parse.unquote_plus(rec["s3"]["object"]["key"])
        parts = key.split("/", 2)
        if len(parts) != 3:
            continue
        head = s3.head_object(Bucket=bucket, Key=key)
        table.put_item(Item={
            "pk": parts[1],
            "sk": f"FILE#{parts[2]}",
            "key": key,
            "size": head["ContentLength"],
            "content_type": head.get("ContentType", "unknown"),
            "uploaded_at": datetime.now(timezone.utc).isoformat(),
        })
