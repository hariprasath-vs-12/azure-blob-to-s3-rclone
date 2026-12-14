#!/usr/bin/env bash
# Usage: ./scripts/migrate.sh <s3-bucket-name>
set -euo pipefail

BUCKET="${1:?Usage: $0 <s3-bucket-name>}"

echo "==> Testing Azure source"
rclone ls azure:

echo "==> Testing S3 destination"
rclone ls "s3:${BUCKET}"

echo "==> Copying Azure -> S3"
rclone copy azure: "s3:${BUCKET}" --progress

echo "==> Verifying"
rclone check azure: "s3:${BUCKET}"

echo "==> Done"
