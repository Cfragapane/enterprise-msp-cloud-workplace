#!/usr/bin/env python3
"""
S3 Object Lock & Ransomware Immutability Audit Script.
Verifies whether critical backup buckets in MinIO or AWS S3 have
Versioning and Object Lock (WORM) enabled according to 3-2-1-1-0 standards.
"""

import os
import sys
import boto3
from botocore.exceptions import ClientError

S3_ENDPOINT = os.getenv("S3_ENDPOINT_URL", "http://10.10.20.20:9000")
AWS_REGION = os.getenv("AWS_REGION", "eu-central-1")
TARGET_BUCKETS = ["veeam-immutable-cust-a", "sql-offsite-backups", "proxmox-dr-configs"]


def audit_buckets():
    s3 = boto3.client(
        "s3",
        endpoint_url=S3_ENDPOINT,
        region_name=AWS_REGION,
    )

    print(f"=== Starting S3 Immutability Audit against {S3_ENDPOINT} ===")
    all_compliant = True

    for bucket in TARGET_BUCKETS:
        try:
            versioning = s3.get_bucket_versioning(Bucket=bucket).get("Status", "Disabled")
            lock_config = s3.get_object_lock_configuration(Bucket=bucket)
            lock_enabled = lock_config["ObjectLockConfiguration"]["ObjectLockEnabled"]

            if versioning == "Enabled" and lock_enabled == "Enabled":
                print(f"[PASS] Bucket '{bucket}': Versioning=Enabled, ObjectLock=Enabled (Ransomware-Safe)")
            else:
                print(f"[WARN] Bucket '{bucket}': Incomplete protection (Versioning={versioning}, Lock={lock_enabled})")
                all_compliant = False

        except ClientError as exc:
            error_code = exc.response["Error"]["Code"]
            print(f"[FAIL] Bucket '{bucket}': Audit failed ({error_code})")
            all_compliant = False

    if not all_compliant:
        sys.exit(1)


if __name__ == "__main__":
    audit_buckets()
