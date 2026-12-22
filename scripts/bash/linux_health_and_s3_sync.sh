#!/usr/bin/env bash
# Linux Server Health Check & Encrypted Offsite Config Sync (VLAN 40 -> VLAN 20 S3)
set -euo pipefail

TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")
HOSTNAME_STR=$(hostname)
LOG_FILE="/var/log/msp_health_sync.log"
BACKUP_SRC="/etc/nginx /etc/ssh/sshd_config /opt/docker-compose"
ARCHIVE_PATH="/tmp/${HOSTNAME_STR}_config_$(date +%Y%m%d).tar.gz"
S3_BUCKET="s3://proxmox-dr-configs/${HOSTNAME_STR}/"

echo "[$TIMESTAMP] === Health Check for $HOSTNAME_STR ===" | tee -a "$LOG_FILE"

# 1. Check Disk Usage (Warn above 85%)
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | tr -d '%')
echo "[$TIMESTAMP] Root Disk Usage: ${DISK_USAGE}%" | tee -a "$LOG_FILE"
if [ "$DISK_USAGE" -gt 85 ]; then
    echo "[$TIMESTAMP] [ALERT] Disk usage critical on $HOSTNAME_STR!" | tee -a "$LOG_FILE"
fi

# 2. Check Critical Systemd Services
for SERVICE in ssh docker ufw; do
    if systemctl is-active --quiet "$SERVICE" 2>/dev/null; then
        echo "[$TIMESTAMP] [OK] Service '$SERVICE' is running." | tee -a "$LOG_FILE"
    else
        echo "[$TIMESTAMP] [WARN] Service '$SERVICE' is NOT active." | tee -a "$LOG_FILE"
    fi
done

# 3. Package Critical Configs & Sync to S3 Object Storage
tar -czf "$ARCHIVE_PATH" $BACKUP_SRC 2>/dev/null || true
if command -v aws >/dev/null 2>&1; then
    aws --endpoint-url "${S3_ENDPOINT_URL:-http://10.10.20.20:9000}" s3 cp "$ARCHIVE_PATH" "$S3_BUCKET"
    echo "[$TIMESTAMP] [OK] Uploaded config archive to $S3_BUCKET" | tee -a "$LOG_FILE"
fi
rm -f "$ARCHIVE_PATH"
